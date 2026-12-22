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
}
