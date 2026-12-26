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

        // SOURCE: RFC 6455, section 5.2
        public init(
            fin: Bool = true,
            reserved: Reserved = [],
            opcode: IETF.RFC.`6455`.Opcode,
            isMasked: Bool = false,
            length: UInt64
        ) {
            self.fin = fin
            self.reserved = reserved
            self.opcode = opcode
            self.isMasked = isMasked
            self.length = length
            self.count = 2 + Self.extended(length)
        }
    }
}

extension IETF.RFC.`6455`.Frame.Header {
    public var size: Int {
        count + (isMasked ? 4 : 0)
    }

    public var isMinimal: Bool {
        count == 2 + Self.extended(length)
    }

    public var first: Byte {
        Byte(bitPattern: (fin ? 0x80 : 0) | reserved.bits | opcode.bits)
    }

    public func write(_ put: (Byte) -> Void) {
        put(first)
        let masked: UInt8 = isMasked ? 0x80 : 0
        let extended = count - 2
        let short: UInt8 =
            switch extended {
            case 0: UInt8(truncatingIfNeeded: length)
            case 2: 126
            default: 127
            }
        put(Byte(bitPattern: masked | short))
        var shift = extended * 8
        while shift > 0 {
            shift -= 8
            put(Byte(bitPattern: UInt8(truncatingIfNeeded: length >> shift)))
        }
    }

    private static func extended(_ length: UInt64) -> Int {
        switch length {
        case ...125: 0
        case ...0xFFFF: 2
        default: 8
        }
    }
}
