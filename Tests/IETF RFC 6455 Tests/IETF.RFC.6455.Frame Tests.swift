import Byte
import IETF_RFC_6455
import Testing

@Suite struct `IETF.RFC.6455.Frame Tests` {
    @Test func `a pong is a final control frame that carries the ping's data`() throws {
        let frame = try IETF.RFC.`6455`.Frame.pong([Byte(0x48), Byte(0x69)])

        #expect(frame.opcode == .pong)
        #expect(frame.fin)
        #expect(frame.mask == nil)
        #expect(frame.payload == [Byte(0x48), Byte(0x69)])
    }

    static func wire(_ frame: IETF.RFC.`6455`.Frame) -> [Byte] {
        var bytes: [Byte] = []
        IETF.RFC.`6455`.Frame.serialize(frame, into: &bytes)
        return bytes
    }

    @Test func `a masked frame is written as section 5.7 shows`() throws {
        let frame = try IETF.RFC.`6455`.Frame.text("Hello", mask: IETF.RFC.`6455`.MaskingKey(0x37, 0xFA, 0x21, 0x3D))
        let wire: [UInt8] = [0x81, 0x85, 0x37, 0xFA, 0x21, 0x3D, 0x7F, 0x9F, 0x4D, 0x51, 0x58]
        #expect(Self.wire(frame) == wire.map(Byte.init(bitPattern:)))
    }

    @Test func `a control frame holds at most 125 bytes, a data frame more, in fragments too`() throws {
        let full = [Byte](repeating: Byte(7), count: 125)
        let over = full + [Byte(7)]
        #expect(try IETF.RFC.`6455`.Frame.ping(full).payload == full)
        #expect(throws: IETF.RFC.`6455`.Frame.Error.controlPayloadTooLarge(126)) { try IETF.RFC.`6455`.Frame.ping(over) }
        #expect(throws: IETF.RFC.`6455`.Frame.Error.controlFrameMustBeFinal) {
            try IETF.RFC.`6455`.Frame(fin: false, opcode: .ping, payload: [])
        }
        let part = try IETF.RFC.`6455`.Frame(fin: false, opcode: .binary, payload: over)
        #expect(!part.fin)
        #expect(part.payload == over)
    }

    struct Tally: RangeReplaceableCollection {
        var startIndex = 0
        var endIndex = 0

        init() {}

        init(count: Int) { endIndex = count }

        subscript(position: Int) -> Byte { Byte(0) }

        func index(after index: Int) -> Int { index + 1 }

        mutating func append(_ element: Byte) { endIndex += 1 }

        mutating func append(contentsOf elements: some Swift.Sequence<Byte>) {
            for element in elements { append(element) }
        }

        mutating func replaceSubrange(_ range: Range<Int>, with elements: some Swift.Collection<Byte>) {
            endIndex += elements.count - range.count
        }

        var count: Int { endIndex }
    }

    @Test func `a frame is written to a buffer that has just enough room to count it`() throws {
        var tally = Tally(count: .max - 4)
        IETF.RFC.`6455`.Frame.serialize(try .text("Hi"), into: &tally)
        #expect(tally.count == .max)
    }
}
