import IETF_RFC_6455
import Testing

@Suite struct `IETF.RFC.6455.Opcode Tests` {
    @Test func `each opcode has the name the RFC gives it`() {
        let opcodes: [IETF.RFC.`6455`.Opcode] = [
            .continuation, .text, .binary, .close, .ping, .pong, IETF.RFC.`6455`.Opcode(rawValue: 0xB),
        ]

        #expect(opcodes.map(\.description) == ["continuation", "text", "binary", "close", "ping", "pong", "opcode(0xb)"])
    }
}
