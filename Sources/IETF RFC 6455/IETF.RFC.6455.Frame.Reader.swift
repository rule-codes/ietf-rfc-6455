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
        var position = start
        guard let first = octet(at: &position) else { return nil }
        let reserved = IETF.RFC.`6455`.Frame.Reserved(rawValue: first)
        guard reserved.isSubset(of: claimed) else { throw .reservedBits }
        let opcode = IETF.RFC.`6455`.Opcode(rawValue: first)
        guard !opcode.isReserved else { throw .opcode(opcode) }
        let fin = first & 0x80 != 0
        guard fin || !opcode.isControl else { throw .fragmentedControl }

        guard let second = octet(at: &position) else { return nil }
        let masked = second & 0x80 != 0
        switch role {
        case .server: guard masked else { throw .unmasked }
        case .client: guard !masked else { throw .masked }
        }
        guard second & 0x7F <= 125 || !opcode.isControl else { throw .controlLength }

        guard let header = IETF.RFC.`6455`.Frame.Header(first, second, { octet(at: &position) }) else { return nil }
        guard header.isMinimal, header.length >> 63 == 0 else { throw .lengthForm }
        guard header.length <= maximum else { throw .frameLength(header.length) }

        var mask: IETF.RFC.`6455`.MaskingKey?
        if masked {
            guard let b0 = octet(at: &position), let b1 = octet(at: &position), let b2 = octet(at: &position),
                let b3 = octet(at: &position)
            else { return nil }
            mask = IETF.RFC.`6455`.MaskingKey(b0, b1, b2, b3)
        }
        guard let length = Int(exactly: header.length), length <= bytes.count - position else { return nil }
        let range = position..<(position + length)
        start = range.upperBound
        return IETF.RFC.`6455`.Frame(part: payload(range, mask), opcode: opcode, fin: fin, mask: mask, reserved: reserved)
    }

    private func octet(at position: inout Int) -> UInt8? {
        guard position >= 0, position < bytes.count else { return nil }
        defer { position += 1 }
        return bytes[position].bitPattern
    }

    private func payload(_ range: Range<Int>, _ mask: IETF.RFC.`6455`.MaskingKey?) -> [Byte] {
        let content = bytes[range]
        guard let mask else { return Array(content) }
        var payload: [Byte] = []
        payload.reserveCapacity(content.count)
        var offset: UInt64 = 0
        for byte in content {
            payload.append(Byte(bitPattern: byte.bitPattern ^ mask.byte(at: offset)))
            offset &+= 1
        }
        return payload
    }
}

extension IETF.RFC.`6455`.Frame.Reader: Swift.Equatable {}
extension IETF.RFC.`6455`.Frame.Reader: Swift.Hashable {}
