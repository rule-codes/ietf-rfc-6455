extension IETF.RFC.`6455`.Closing {
    public enum Error: Swift.Error, Hashable, Sendable {
        case sent
        case received
        case ended
    }
}
