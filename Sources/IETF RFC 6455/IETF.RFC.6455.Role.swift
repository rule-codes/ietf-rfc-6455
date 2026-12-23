extension IETF.RFC.`6455` {
    @frozen public enum Role: Hashable, Sendable {
        case client
        case server
    }
}
