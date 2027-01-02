extension IETF.RFC.`6455`.Closing {
    public enum Error: Swift.Error, Hashable {
        case sent
        case received
        case ended
    }
}
