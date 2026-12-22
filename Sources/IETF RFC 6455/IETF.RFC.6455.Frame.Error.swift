extension IETF.RFC.`6455`.Frame {
    public enum Error: Swift.Error, Sendable, Equatable {
        case controlFrameMustBeFinal

        case controlPayloadTooLarge(_ size: Int)

        case truncated(_ size: Int)

        case reservedOpcode(_ opcode: UInt8)

        case invalidPayloadLength

        case invalidCloseCode(_ code: UInt16)
    }
}

extension IETF.RFC.`6455`.Frame.Error: CustomStringConvertible {
    public var description: String {
        switch self {
        case .controlFrameMustBeFinal:
            return "Control frames must have FIN bit set"

        case .controlPayloadTooLarge(let size):
            return "Control frame payload too large: \(size) bytes (max 125)"

        case .truncated(let size):
            return "Frame truncated: \(size) bytes"

        case .reservedOpcode(let opcode):
            return "Reserved opcode: 0x\(String(opcode, radix: 16))"

        case .invalidPayloadLength:
            return "Invalid payload length encoding"

        case .invalidCloseCode(let code):
            return "Close code \(code) must not be sent in a close frame"
        }
    }
}

extension IETF.RFC.`6455`.Frame.Error: Swift.Hashable {}
