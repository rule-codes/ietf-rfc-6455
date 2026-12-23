internal import Byte
internal import IETF_RFC_3986
public import IETF_RFC_9110

extension IETF.RFC.`6455`.Handshake {
    public func request<Content>(
        of content: Content.Type = Never.self
    ) -> IETF.RFC.`9110`.Message.Request<Content> {
        var authority: [Byte] = []
        IETF.RFC.`3986`.URI.Authority.serialize(host.authority, into: &authority)
        let name = String(decoding: authority.lazy.map(\.bitPattern), as: UTF8.self)
        var headers: IETF.RFC.`9110`.Message.Headers = [
            IETF.RFC.`9110`.Field(name: .host, value: IETF.RFC.`9110`.Field.Value(unchecked: name)),
            .upgrade,
            .connection,
            IETF.RFC.`9110`.Field(name: .webSocketKey, value: IETF.RFC.`9110`.Field.Value(unchecked: key.text)),
            IETF.RFC.`9110`.Field(name: .webSocketVersion, value: .webSocketVersion),
        ]
        if let origin { headers.append(IETF.RFC.`9110`.Field(name: .origin, value: origin)) }
        if !subprotocols.isEmpty {
            let list = subprotocols.map(\.description).joined(separator: ", ")
            headers.append(IETF.RFC.`9110`.Field(name: .webSocketProtocol, value: IETF.RFC.`9110`.Field.Value(unchecked: list)))
        }
        return IETF.RFC.`9110`.Message.Request(method: .get, target: target, headers: headers)
    }

    public init<Content>(
        _ request: IETF.RFC.`9110`.Message.Request<Content>,
        version: IETF.RFC.`9110`.Version
    ) throws(Error) {
        let headers = request.headers
        guard request.method == .get else { throw .method }
        guard version.major > 1 || (version.major == 1 && version.minor >= 1) else { throw .http }
        guard let authority = headers.single(.host) else { throw .host }
        let host: IETF.RFC.`9110`.Host
        do throws(IETF.RFC.`9110`.Host.Error) { host = try IETF.RFC.`9110`.Host(authority) } catch { throw .host }
        guard headers.holds("websocket", in: .upgrade) else { throw .upgrade }
        guard headers.holds("upgrade", in: .connection) else { throw .connection }
        guard let number = headers.single(.webSocketVersion), number == IETF.RFC.`9110`.Field.Value.webSocketVersion.text else {
            throw .version
        }
        guard let key = headers.single(.webSocketKey).flatMap({ Key($0) }) else { throw .key }
        var subprotocols: [IETF.RFC.`9110`.Token] = []
        let members = headers.members(.webSocketProtocol)
        subprotocols.reserveCapacity(members.count)
        for member in members {
            do throws(IETF.RFC.`9110`.Token.Error) {
                subprotocols.append(try IETF.RFC.`9110`.Token(member))
            } catch { throw .subprotocol }
        }
        try self.init(
            target: request.target,
            host: host,
            key: key,
            origin: headers[.origin].first,
            subprotocols: subprotocols
        )
    }
}
