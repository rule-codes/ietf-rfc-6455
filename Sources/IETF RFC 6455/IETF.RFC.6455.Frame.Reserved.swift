extension IETF.RFC.`6455`.Frame {
    public struct Reserved: OptionSet, Hashable, Sendable {
        public let rawValue: UInt8

        public init(rawValue: UInt8) {
            self.rawValue = rawValue & 0x70
        }
    }
}

extension IETF.RFC.`6455`.Frame.Reserved {
    public static let rsv1 = Self(rawValue: 0x40)

    public static let rsv2 = Self(rawValue: 0x20)

    public static let rsv3 = Self(rawValue: 0x10)
}

extension IETF.RFC.`6455`.Frame.Reserved {
    var bits: UInt8 {
        rawValue
    }
}
