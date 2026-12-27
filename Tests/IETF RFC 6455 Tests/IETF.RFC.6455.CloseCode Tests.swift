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

    @Test func `each range of section 7.4.2 begins and ends where the RFC says`() {
        let codes = [999, 1000, 2999, 3000, 3999, 4000, 4999, 5000].map { IETF.RFC.`6455`.CloseCode(rawValue: $0) }
        #expect(codes.map(\.isProtocolDefined) == [false, true, true, false, false, false, false, false])
        #expect(codes.map(\.isLibraryCode) == [false, false, false, true, true, false, false, false])
        #expect(codes.map(\.isApplicationCode) == [false, false, false, false, false, true, true, false])
        #expect(!(codes[1] < codes[1]))
    }
}
