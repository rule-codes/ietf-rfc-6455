import Byte
import IETF_RFC_6455
import Testing

@Suite struct `IETF.RFC.6455.Message Tests` {
    typealias Message = IETF.RFC.`6455`.Message

    @Test func `a message is cut into fragments of at most the maximum`() {
        let frames = Message.text("Hello").frames(maximum: 2)
        #expect(frames.map(\.opcode) == [.text, .continuation, .continuation])
        #expect(frames.map(\.fin) == [false, false, true])
        #expect(frames.map(\.payload) == [[Byte](utf8: "He"), [Byte](utf8: "ll"), [Byte](utf8: "o")])
    }

    @Test func `a message that fits is one frame`() {
        for (message, maximum) in [(Message.binary([]), 1), (.text("ab"), 2), (.text("ab"), .max)] as [(Message, UInt64)] {
            let frames = message.frames(maximum: maximum)
            #expect(frames.count == 1)
            #expect(frames[0].fin)
        }
        #expect(Message.text("ab").frames(maximum: 0).count == 2)
    }

    @Test func `each fragment gets its own mask`() {
        var key: UInt32 = 0
        let frames = Message.text("abc").frames(maximum: 1) {
            key += 1
            return IETF.RFC.`6455`.MaskingKey(value: key)
        }
        #expect(frames.map(\.mask) == [.init(value: 1), .init(value: 2), .init(value: 3)])
    }
}
