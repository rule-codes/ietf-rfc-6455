extension IETF.RFC.`6455`.Frame {
    public enum Limits {
    }
}

extension IETF.RFC.`6455`.Frame.Limits {
    public static let maxControlPayload = 125

    public static let maxPayload7Bit = 125

    public static let maxPayload16Bit = 65535

    public static let minHeaderSize = 2
}
