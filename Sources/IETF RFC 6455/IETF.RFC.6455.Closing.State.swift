extension IETF.RFC.`6455`.Closing {
    @frozen public enum State: Hashable {
        case open
        case sent
        case received
        case finished
        case ended
    }
}
