public import IETF_RFC_9110

extension IETF.RFC.`6455`.Handshake {
    public enum Error: Swift.Error, Hashable, Sendable {
        case method
        case http
        case host
        case upgrade
        case connection
        case key
        case version
        case subprotocol
        case status(IETF.RFC.`9110`.Status)
        case accept
        case extensions
    }
}

extension IETF.RFC.`6455`.Handshake.Error {
    public func response<Content>(
        _ content: Content? = nil
    ) -> IETF.RFC.`9110`.Message.Response<Content> {
        guard self == .version else { return IETF.RFC.`9110`.Message.Response(status: .badRequest, content: content) }
        return IETF.RFC.`9110`.Message.Response(
            status: .upgradeRequired,
            headers: [
                .upgrade, .connection,
                IETF.RFC.`9110`.Field(name: .webSocketVersion, value: .webSocketVersion),
            ],
            content: content
        )
    }
}
