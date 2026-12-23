public import Byte

extension IETF.RFC.`6455` {
    public enum Event: Hashable, Sendable {
        case message(Message)
        case ping([Byte])
        case pong([Byte])
        case close(Close)
    }
}
