public import Byte

extension IETF.RFC.`6455`.Frame {
    // SOURCE: RFC 6455, section 5.2
    public struct Header: Sendable, Hashable {
        public let fin: Bool

        public let reserved: Reserved

        public let opcode: IETF.RFC.`6455`.Opcode

        public let isMasked: Bool

        public let length: UInt64

        public let count: Int

        public init?(reading bytes: some Swift.RandomAccessCollection<Byte>) {
            var index = bytes.startIndex
            func next() -> UInt8? {
                guard index < bytes.endIndex else { return nil }
                defer { bytes.formIndex(after: &index) }
                return bytes[index].bitPattern
            }
            guard let first = next(), let second = next() else { return nil }
            let short = second & 0x7F
            let extended =
                switch short {
                case 126: 2
                case 127: 8
                default: 0
                }
            var length: UInt64 = extended == 0 ? UInt64(short) : 0
            for _ in 0..<extended {
                guard let octet = next() else { return nil }
                length = length << 8 | UInt64(octet)
            }
            self.fin = first & 0x80 != 0
            self.reserved = Reserved(rawValue: first)
            self.opcode = IETF.RFC.`6455`.Opcode(rawValue: first)
            self.isMasked = second & 0x80 != 0
            self.length = length
            self.count = 2 + extended
        }
    }
}

extension IETF.RFC.`6455`.Frame.Header {
    public var size: Int {
        count + (isMasked ? 4 : 0)
    }

    public var isMinimal: Bool {
        count == Self.size(length: length, mask: nil)
    }

    public var first: Byte {
        Self.first(fin: fin, reserved: reserved, opcode: opcode)
    }

    public static func size(length: UInt64, mask: IETF.RFC.`6455`.MaskingKey?) -> Int {
        let extended =
            switch length {
            case ...125: 0
            case ...0xFFFF: 2
            default: 8
            }
        return 2 + extended + (mask == nil ? 0 : 4)
    }

    public static func write(
        fin: Bool,
        reserved: IETF.RFC.`6455`.Frame.Reserved,
        opcode: IETF.RFC.`6455`.Opcode,
        mask: IETF.RFC.`6455`.MaskingKey?,
        length: UInt64,
        _ put: (Byte) -> Void
    ) {
        put(first(fin: fin, reserved: reserved, opcode: opcode))
        let masked: UInt8 = mask == nil ? 0 : 0x80
        let extended: Int
        switch length {
        case ...125:
            put(Byte(bitPattern: masked | UInt8(truncatingIfNeeded: length)))
            extended = 0

        case ...0xFFFF:
            put(Byte(bitPattern: masked | 126))
            extended = 2

        default:
            put(Byte(bitPattern: masked | 127))
            extended = 8
        }
        var shift = extended * 8
        while shift > 0 {
            shift -= 8
            put(Byte(bitPattern: UInt8(truncatingIfNeeded: length >> shift)))
        }
        if let mask {
            put(Byte(bitPattern: mask.bytes.0))
            put(Byte(bitPattern: mask.bytes.1))
            put(Byte(bitPattern: mask.bytes.2))
            put(Byte(bitPattern: mask.bytes.3))
        }
    }

    private static func first(
        fin: Bool,
        reserved: IETF.RFC.`6455`.Frame.Reserved,
        opcode: IETF.RFC.`6455`.Opcode
    ) -> Byte {
        Byte(bitPattern: (fin ? 0x80 : 0) | reserved.bits | opcode.bits)
    }
}
