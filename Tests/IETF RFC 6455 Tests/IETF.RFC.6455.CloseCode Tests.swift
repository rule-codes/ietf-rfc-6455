import IETF_RFC_6455
import Testing

@Suite struct `IETF.RFC.6455.CloseCode Tests` {
    @Test func `close codes order by their value`() {
        #expect(IETF.RFC.`6455`.CloseCode.normalClosure < .goingAway)
        #expect(!(IETF.RFC.`6455`.CloseCode.goingAway < .normalClosure))
    }

    @Test func `each registered close code has the name the RFC gives it`() {
        let codes: [IETF.RFC.`6455`.CloseCode] = [
            .normalClosure, .goingAway, .protocolError, .unsupportedData, .noStatusReceived, .abnormalClosure,
            .invalidPayloadData, .policyViolation, .messageTooLarge, .mandatoryExtension, .internalError,
            .tlsHandshakeFailed, IETF.RFC.`6455`.CloseCode(rawValue: 4000),
        ]

        #expect(
            codes.map(\.description) == [
                "normal closure", "going away", "protocol error", "unsupported data", "no status received",
                "abnormal closure", "invalid payload data", "policy violation", "message too large",
                "mandatory extension", "internal error", "TLS handshake failed", "close code 4000",
            ]
        )
    }
}
