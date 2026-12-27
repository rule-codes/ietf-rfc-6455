import Byte
import IETF_RFC_6455
import Testing

@Suite struct `IETF.RFC.6455.Close Tests` {
    typealias Close = IETF.RFC.`6455`.Close
    typealias Violation = IETF.RFC.`6455`.Violation

    static func payload(_ values: [UInt8]) -> [Byte] { values.map(Byte.init(bitPattern:)) }

    @Test func `a close is written and read again`() throws {
        for close in [Close(), try Close(.normalClosure), try Close(.goingAway, reason: String(repeating: "é", count: 61))] {
            #expect(try Close(payload: close.frame().payload) == close)
        }
        #expect(try Close(.normalClosure, reason: "a").frame().payload == Self.payload([0x03, 0xE8, 0x61]))
    }

    @Test func `a payload that breaks a rule is refused with its close code`() {
        #expect(throws: Violation.closeLength) { try Close(payload: Self.payload([3])) }
        #expect(throws: Violation.closeReason) { try Close(payload: Self.payload([0x03, 0xE8, 0xFF])) }
        for code: UInt16 in [0, 999, 1004, 1005, 1006, 1015, 1016, 2999, 5000, 65535] {
            let payload = Self.payload([UInt8(code >> 8), UInt8(code & 0xFF)])
            #expect(throws: Violation.closeCode(.init(rawValue: code))) { try Close(payload: payload) }
        }
        #expect(Violation.closeLength.code == .protocolError)
        #expect(Violation.closeCode(.noStatusReceived).code == .protocolError)
        #expect(Violation.closeReason.code == .invalidPayloadData)
    }

    @Test func `a close that may not be sent is not made`() {
        #expect(throws: IETF.RFC.`6455`.Frame.Error.invalidCloseCode(1006)) { try Close(.abnormalClosure) }
        #expect(throws: IETF.RFC.`6455`.Frame.Error.controlPayloadTooLarge(126)) {
            try Close(.normalClosure, reason: String(repeating: "a", count: 124))
        }
    }

    @Test func `a reason of 123 bytes fills a close frame`() throws {
        let close = try Close(.normalClosure, reason: String(repeating: "a", count: 123))
        #expect(close.frame().payload.count == 125)
    }
}
