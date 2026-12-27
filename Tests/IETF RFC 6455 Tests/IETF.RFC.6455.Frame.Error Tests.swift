import IETF_RFC_6455
import Testing

@Suite struct `IETF.RFC.6455.Frame.Error Tests` {
    @Test func `each error says what is wrong with the frame`() {
        let errors: [IETF.RFC.`6455`.Frame.Error] = [
            .controlFrameMustBeFinal, .controlPayloadTooLarge(126), .reservedOpcode(0xB), .invalidCloseCode(1006),
        ]

        #expect(
            errors.map(\.description) == [
                "Control frames must have FIN bit set", "Control frame payload too large: 126 bytes (max 125)",
                "Reserved opcode: 0xb", "Close code 1006 must not be sent in a close frame",
            ]
        )
    }
}
