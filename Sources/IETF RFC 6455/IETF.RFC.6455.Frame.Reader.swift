internal import Binary
public import Byte

extension IETF.RFC.`6455`.Frame {
    public struct Reader: Sendable {
        public let role: IETF.RFC.`6455`.Role
        public let maximum: UInt64
        public let claimed: IETF.RFC.`6455`.Frame.Reserved
        private var bytes: [Byte] = []
        private var start = 0
        private var violation: IETF.RFC.`6455`.Violation?

        public init(role: IETF.RFC.`6455`.Role, maximum: UInt64, claimed: IETF.RFC.`6455`.Frame.Reserved = []) {
            self.role = role
            self.maximum = maximum
            self.claimed = claimed
        }
    }
}

extension IETF.RFC.`6455`.Frame.Reader {
    public mutating func append(_ piece: some Swift.Collection<Byte>) {
        guard violation == nil else { return }
        if start == bytes.count {
            bytes.removeAll(keepingCapacity: true)
            start = 0
        } else if start > bytes.count / 2 {
            bytes.removeFirst(start)
            start = 0
        }
        bytes.append(contentsOf: piece)
    }

    public mutating func next() throws(IETF.RFC.`6455`.Violation) -> IETF.RFC.`6455`.Frame? {
        if let violation { throw violation }
        do throws(IETF.RFC.`6455`.Violation) {
            return try frame()
        } catch {
            violation = error
            bytes = []
            start = 0
            throw error
        }
    }

    private mutating func frame() throws(IETF.RFC.`6455`.Violation) -> IETF.RFC.`6455`.Frame? {
        guard bytes.count > start else { return nil }
        let first = bytes[start].bitPattern
        let reserved = IETF.RFC.`6455`.Frame.Reserved(rawValue: first)
        guard reserved.isSubset(of: claimed) else { throw .reservedBits }
        let opcode = IETF.RFC.`6455`.Opcode(rawValue: first)
        guard !opcode.isReserved else { throw .opcode(opcode) }
        let fin = first & 0x80 != 0
        guard fin || !opcode.isControl else { throw .fragmentedControl }

        guard bytes.count - start >= 2 else { return nil }
        let second = bytes[start + 1].bitPattern
        let masked = second & 0x80 != 0
        switch role {
        case .server: guard masked else { throw .unmasked }
        case .client: guard !masked else { throw .masked }
        }
        let short = second & 0x7F
        guard short <= 125 || !opcode.isControl else { throw .controlLength }

        guard let (length, end) = try length(short, at: start + 2) else { return nil }
        guard length <= maximum else { throw .frameLength(length) }

        let body = masked ? end + 4 : end
        guard bytes.count >= body, UInt64(bytes.count - body) >= length else { return nil }
        let range = body..<(body + Int(length))
        let mask =
            masked
            ? IETF.RFC.`6455`.MaskingKey(
                bytes[end].bitPattern,
                bytes[end + 1].bitPattern,
                bytes[end + 2].bitPattern,
                bytes[end + 3].bitPattern
            ) : nil
        start = range.upperBound
        return IETF.RFC.`6455`.Frame(part: payload(range, mask), opcode: opcode, fin: fin, mask: mask, reserved: reserved)
    }

    private func length(_ short: UInt8, at offset: Int) throws(IETF.RFC.`6455`.Violation) -> (length: UInt64, end: Int)? {
        switch short {
        case 126:
            guard bytes.count >= offset + 2 else { return nil }
            guard let length = UInt16(bytes: bytes[offset..<(offset + 2)], endianness: .big), length > 125 else {
                throw .lengthForm
            }
            return (UInt64(length), offset + 2)

        case 127:
            guard bytes.count >= offset + 8 else { return nil }
            guard let length = UInt64(bytes: bytes[offset..<(offset + 8)], endianness: .big), length > 0xFFFF,
                length >> 63 == 0
            else { throw .lengthForm }
            return (length, offset + 8)

        default:
            return (UInt64(short), offset)
        }
    }

    private func payload(_ range: Range<Int>, _ mask: IETF.RFC.`6455`.MaskingKey?) -> [Byte] {
        guard let mask else { return Array(bytes[range]) }
        var payload: [Byte] = []
        payload.reserveCapacity(range.count)
        for index in range {
            let key = mask.byte(at: UInt64(index - range.lowerBound))
            payload.append(Byte(bitPattern: bytes[index].bitPattern ^ key))
        }
        return payload
    }
}
