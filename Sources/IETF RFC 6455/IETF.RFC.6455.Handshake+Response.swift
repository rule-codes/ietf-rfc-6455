public import IETF_RFC_9110

extension IETF.RFC.`6455`.Handshake {
    public func response<Content>(
        subprotocol: IETF.RFC.`9110`.Token? = nil,
        of content: Content.Type = Never.self
    ) throws(Error) -> IETF.RFC.`9110`.Message.Response<Content> {
        var headers: IETF.RFC.`9110`.Message.Headers = [
            .upgrade,
            .connection,
            IETF.RFC.`9110`.Field(name: .webSocketAccept, value: IETF.RFC.`9110`.Field.Value(unchecked: key.accept)),
        ]
        if let subprotocol {
            guard subprotocols.contains(subprotocol) else { throw .subprotocol }
            headers.append(
                IETF.RFC.`9110`.Field(name: .webSocketProtocol, value: IETF.RFC.`9110`.Field.Value(unchecked: subprotocol.description))
            )
        }
        return IETF.RFC.`9110`.Message.Response(status: .switchingProtocols, headers: headers)
    }

    public func subprotocol<Content>(
        in response: IETF.RFC.`9110`.Message.Response<Content>
    ) throws(Error) -> IETF.RFC.`9110`.Token? {
        let headers = response.headers
        guard response.status == .switchingProtocols else { throw .status(response.status) }
        guard headers.single(.upgrade)?.lowercased() == "websocket" else { throw .upgrade }
        guard headers.holds("upgrade", in: .connection) else { throw .connection }
        guard headers.single(.webSocketAccept) == key.accept else { throw .accept }
        guard headers.members(.webSocketExtensions).isEmpty else { throw .extensions }
        guard !headers[.webSocketProtocol].isEmpty else { return nil }
        guard let name = headers.single(.webSocketProtocol),
            let subprotocol = subprotocols.first(where: { $0.description == name })
        else { throw .subprotocol }
        return subprotocol
    }
}
