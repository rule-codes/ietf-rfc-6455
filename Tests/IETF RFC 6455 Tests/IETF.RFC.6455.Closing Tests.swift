import Byte
import IETF_RFC_6455
import Testing

@Suite struct `IETF.RFC.6455.Closing Tests` {
    typealias Close = IETF.RFC.`6455`.Close
    typealias Closing = IETF.RFC.`6455`.Closing

    @Test func `the side that closes first waits for the answer`() throws {
        var closing = Closing(role: .client)
        #expect(closing.state == .open)
        #expect(closing.code == nil)
        try closing.send(Close(.normalClosure))
        #expect(closing.state == .sent)
        #expect(closing.answer == nil)
        #expect(throws: Closing.Error.sent) { try closing.send(Close()) }
        try closing.receive(Close(.normalClosure))
        #expect(closing.state == .finished)
        #expect(!closing.disconnects)
        #expect(!closing.isClean)
        closing.end()
        #expect(closing.state == .ended)
        #expect(closing.isClean)
        #expect(closing.code == .normalClosure)
    }

    @Test func `the side that is asked answers with the same code and a server disconnects`() throws {
        var closing = Closing(role: .server)
        try closing.receive(Close(.goingAway, reason: "bye"))
        #expect(closing.state == .received)
        let answer = try #require(closing.answer)
        #expect(try answer == Close(.goingAway))
        #expect(!closing.disconnects)
        try closing.send(answer)
        #expect(closing.disconnects)
        #expect(throws: Closing.Error.received) { try closing.receive(Close()) }
        closing.end()
        #expect(!closing.disconnects)
        #expect(throws: Closing.Error.ended) { try closing.send(Close()) }
        #expect(throws: Closing.Error.ended) { try closing.receive(Close()) }
    }

    @Test func `a close without a code is reported as no status`() throws {
        var closing = Closing(role: .server)
        try closing.receive(Close())
        #expect(closing.answer == Close())
        #expect(closing.code == .noStatusReceived)
    }

    @Test func `a connection that just ends is an abnormal closure`() throws {
        var closing = Closing(role: .client)
        closing.end()
        #expect(closing.code == .abnormalClosure)
        #expect(!closing.isClean)
        var asked = Closing(role: .client)
        try asked.send(Close(.normalClosure))
        asked.end()
        #expect(asked.code == .abnormalClosure)
        #expect(!asked.isClean)
    }
}
