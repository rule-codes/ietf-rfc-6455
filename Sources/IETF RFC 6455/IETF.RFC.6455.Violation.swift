extension IETF.RFC.`6455` {
    public enum Violation: Swift.Error, Hashable, Sendable {
        case reservedBits
        case opcode(Opcode)
        case fragmentedControl
        case controlLength
        case lengthForm
        case unmasked
        case masked
        case frameLength(UInt64)
        case messageLength(UInt64)
        case continuation
        case interleaved
        case text
        case closeLength
        case closeCode(CloseCode)
        case closeReason
    }
}

extension IETF.RFC.`6455`.Violation {
    public var code: IETF.RFC.`6455`.CloseCode {
        switch self {
        case .frameLength, .messageLength: .messageTooLarge
        case .text, .closeReason: .invalidPayloadData

        case .reservedBits, .opcode, .fragmentedControl, .controlLength, .lengthForm, .unmasked, .masked, .continuation,
            .interleaved, .closeLength, .closeCode:
            .protocolError
        }
    }
}
