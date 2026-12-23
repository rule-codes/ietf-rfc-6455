import Byte
import IETF_RFC_6455
import Testing

@Suite struct `IETF.RFC.6455.Message.Reader Tests` {
    typealias Frame = IETF.RFC.`6455`.Frame
    typealias Message = IETF.RFC.`6455`.Message
    typealias Violation = IETF.RFC.`6455`.Violation

    static func part(_ opcode: IETF.RFC.`6455`.Opcode, _ values: [UInt8], fin: Bool = true) throws -> Frame {
        try Frame(fin: fin, opcode: opcode, payload: values.map(Byte.init(bitPattern:)))
    }

    static func events(_ frames: [Frame], maximum: UInt64 = 1 << 20) throws(Violation) -> [IETF.RFC.`6455`.Event] {
        var reader = Message.Reader(maximum: maximum)
        var events: [IETF.RFC.`6455`.Event] = []
        for frame in frames {
            if let event = try reader.read(frame) { events.append(event) }
        }
        return events
    }

    @Test func `control frames stand between the fragments of a message`() throws {
        let events = try Self.events([
            Self.part(.text, [0x48, 0x65, 0x6C], fin: false), Frame.ping([Byte(bitPattern: 1)]), Self.part(.continuation, [], fin: false),
            Frame.pong(), Self.part(.continuation, [0x6C, 0x6F]), Self.part(.binary, [2]),
        ])
        #expect(
            events == [
                .ping([Byte(bitPattern: 1)]), .pong([]), .message(.text("Hello")), .message(.binary([Byte(bitPattern: 2)])),
            ]
        )
    }

    @Test func `text is checked across fragments cut at any byte`() throws {
        let text = "aé€😀\u{D7FF}\u{E000}\u{10FFFF}"
        for size in 1...text.utf8.count {
            let frames = Message.text(text).frames(maximum: UInt64(size))
            #expect(try Self.events(frames) == [.message(.text(text))])
        }
    }

    @Test func `text that is not UTF-8 is refused where it breaks`() throws {
        for bytes: [UInt8] in [
            [0x80], [0xC0, 0x80], [0xC1, 0xBF], [0xE0, 0x9F, 0xBF], [0xED, 0xA0, 0x80], [0xF0, 0x8F, 0xBF, 0xBF],
            [0xF4, 0x90, 0x80, 0x80], [0xF5], [0xFF], [0xC3, 0x28], [0xE2, 0x82, 0x28],
        ] {
            #expect(String(validating: bytes, as: UTF8.self) == nil)
            let whole = try Self.part(.text, bytes, fin: false)
            #expect(throws: Violation.text) { try Self.events([whole]) }
            let parts = try bytes.enumerated().map { try Self.part($0.offset == 0 ? .text : .continuation, [$0.element], fin: false) }
            #expect(throws: Violation.text) { try Self.events(parts) }
        }
        for bytes: [UInt8] in [[0xC3], [0xE2, 0x82], [0xF0, 0x9F, 0x98]] {
            let open = try Self.part(.text, bytes, fin: false)
            #expect(try Self.events([open]).isEmpty)
            let end = try Self.part(.continuation, [])
            #expect(throws: Violation.text) { try Self.events([open, end]) }
        }
        #expect(Violation.text.code == .invalidPayloadData)
    }

    @Test func `the order of fragments is held`() throws {
        let lone = try Self.part(.continuation, [])
        let open = try Self.part(.text, [], fin: false)
        let other = try Self.part(.binary, [])
        #expect(throws: Violation.continuation) { try Self.events([lone]) }
        #expect(throws: Violation.interleaved) { try Self.events([open, other]) }
        #expect(throws: Violation.continuation) { try Self.events([other, lone]) }
        #expect(Violation.continuation.code == .protocolError)
        #expect(Violation.interleaved.code == .protocolError)
    }

    @Test func `the maximum holds for the whole message`() throws {
        let part = try Self.part(.binary, [1, 2, 3], fin: false)
        let fits = try Self.part(.continuation, [4])
        let over = try Self.part(.continuation, [4, 5])
        #expect(try Self.events([part, fits, part, fits], maximum: 4).count == 2)
        #expect(throws: Violation.messageLength(5)) { try Self.events([part, over], maximum: 4) }
        #expect(Violation.messageLength(5).code == .messageTooLarge)
    }

    @Test func `after a close nothing more is read and after a broken rule all is refused`() throws {
        let close = try IETF.RFC.`6455`.Close(.goingAway, reason: "bye")
        #expect(try Self.events([close.frame(), Frame.text("late"), Frame.ping()]) == [.close(close)])
        var reader = Message.Reader(maximum: 10)
        let lone = try Self.part(.continuation, [])
        #expect(throws: Violation.continuation) { try reader.read(lone) }
        #expect(throws: Violation.continuation) { try reader.read(Frame.text("a")) }
    }

    @Test func `one long message is the same in one and in many fragments`() throws {
        let message = Message.binary((0..<300_000).map { Byte(bitPattern: UInt8(truncatingIfNeeded: $0 &* 31)) })
        for size: UInt64 in [.max, 65536, 1000] {
            var key: UInt32 = 0
            let frames = message.frames(maximum: size) {
                key += 1
                return IETF.RFC.`6455`.MaskingKey(value: key)
            }
            var wire: [Byte] = []
            for frame in frames { Frame.serialize(frame, into: &wire) }
            var source = Frame.Reader(role: .server, maximum: 300_000)
            var reader = Message.Reader(maximum: 300_000)
            source.append(wire)
            var events: [IETF.RFC.`6455`.Event] = []
            while let frame = try source.next() {
                if let event = try reader.read(frame) { events.append(event) }
            }
            #expect(events == [.message(message)])
        }
    }
}
