public import Byte

extension IETF.RFC.`6455`.Frame {
    // SOURCE: RFC 6455, section 5.2
    public struct Header: Sendable, Hashable {
        public let fin: Bool

        public let reserved: Reserved

        public let opcode: IETF.RFC.`6455`.Opcode

        public let isMasked: Bool

        public let length: UInt64

        let form: Form

        public init?(reading bytes: some Swift.RandomAccessCollection<Byte>) {
            var octets = bytes.makeIterator()
            guard let first = octets.next()?.bitPattern, let second = octets.next()?.bitPattern else { return nil }
            self.init(first, second) { octets.next()?.bitPattern }
        }

        init?(_ first: UInt8, _ second: UInt8, _ next: () -> UInt8?) {
            let form: Form =
                switch second & 0x7F {
                case 126: .medium
                case 127: .long
                default: .short
                }
            var length = form == .short ? UInt64(second & 0x7F) : 0
            for _ in form.shifts {
                guard let octet = next() else { return nil }
                length = length << 8 | UInt64(octet)
            }
            self.fin = first & 0x80 != 0
            self.reserved = Reserved(rawValue: first)
            self.opcode = IETF.RFC.`6455`.Opcode(rawValue: first)
            self.isMasked = second & 0x80 != 0
            self.length = length
            self.form = form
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
            self.form = Form(minimal: length)
        }
    }
}

extension IETF.RFC.`6455`.Frame.Header {
    public var count: Int {
        form.size(isMasked: false)
    }

    public var size: Int {
        form.size(isMasked: isMasked)
    }

    public var isMinimal: Bool {
        form == Form(minimal: length)
    }

    public var first: Byte {
        Byte(bitPattern: (fin ? 0x80 : 0) | reserved.bits | opcode.bits)
    }

    public func write(_ put: (Byte) -> Void) {
        put(first)
        let masked: UInt8 = isMasked ? 0x80 : 0
        let short: UInt8 =
            switch form {
            case .short: UInt8(truncatingIfNeeded: length)
            case .medium: 126
            case .long: 127
            }
        put(Byte(bitPattern: masked | short))
        for shift in form.shifts {
            put(Byte(bitPattern: UInt8(truncatingIfNeeded: length >> shift)))
        }
    }
}
