import Byte
import IETF_RFC_6455
import Testing

@Suite struct `IETF.RFC.6455.Handshake Tests` {
    typealias Handshake = IETF.RFC.`6455`.Handshake
    typealias Request = IETF.RFC.`9110`.Message.Request<Never>
    typealias Response = IETF.RFC.`9110`.Message.Response<Never>
    typealias Name = IETF.RFC.`9110`.Field.Name

    static func handshake(_ subprotocols: [String] = ["chat", "superchat"]) throws -> Handshake {
        try Handshake(
            target: IETF.RFC.`9110`.Target("/chat"),
            host: IETF.RFC.`9110`.Host("server.example.com"),
            key: #require(Handshake.Key("dGhlIHNhbXBsZSBub25jZQ==")),
            origin: IETF.RFC.`9110`.Field.Value("http://example.com"),
            subprotocols: subprotocols.map { try IETF.RFC.`9110`.Token($0) }
        )
    }

    static func texts(_ headers: IETF.RFC.`9110`.Message.Headers) -> [String] { headers.map(\.description) }

    static func replaced(_ headers: IETF.RFC.`9110`.Message.Headers, _ name: Name, _ values: [String]) throws -> IETF.RFC.`9110`.Message.Headers {
        var headers = headers
        headers.remove(name)
        for value in values { headers.append(IETF.RFC.`9110`.Field(name: name, value: try IETF.RFC.`9110`.Field.Value(value))) }
        return headers
    }

    @Test func `the request of section 1.3 is written and read again`() throws {
        let handshake = try Self.handshake()
        let request: Request = handshake.request()
        #expect(request.method == .get)
        #expect(
            Self.texts(request.headers) == [
                "Host: server.example.com", "Upgrade: websocket", "Connection: Upgrade",
                "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==", "Sec-WebSocket-Version: 13", "Origin: http://example.com",
                "Sec-WebSocket-Protocol: chat, superchat",
            ]
        )
        #expect(try Handshake(request, version: .init(major: 1, minor: 1)) == handshake)
    }

    @Test func `a host keeps its port and its address form`() throws {
        for host in ["server.example.com:8080", "[2001:db8::1]:81", "127.0.0.1"] {
            let handshake = try Handshake(
                target: IETF.RFC.`9110`.Target("/"),
                host: IETF.RFC.`9110`.Host(host),
                key: #require(Handshake.Key(nonce: [Byte](repeating: Byte(bitPattern: 0), count: 16)))
            )
            let request: Request = handshake.request()
            #expect(request.headers[.host].map(\.text) == [host])
            #expect(try Handshake(request, version: .init(major: 1, minor: 1)) == handshake)
        }
    }

    @Test func `the answer of section 1.3 is written and checked`() throws {
        let handshake = try Self.handshake()
        let chat = try IETF.RFC.`9110`.Token("chat")
        let response: Response = try handshake.response(subprotocol: chat)
        #expect(response.status.code == 101)
        #expect(
            Self.texts(response.headers) == [
                "Upgrade: websocket", "Connection: Upgrade", "Sec-WebSocket-Accept: s3pPLMBiTxaQ9kYGzzhZRbK+xOo=",
                "Sec-WebSocket-Protocol: chat",
            ]
        )
        #expect(try handshake.subprotocol(in: response) == chat)
        let plain: Response = try handshake.response()
        #expect(try handshake.subprotocol(in: plain) == nil)
    }

    @Test func `lists and letter case in a request are read`() throws {
        var request: Request = try Self.handshake().request()
        request.headers = try Self.replaced(request.headers, .connection, ["keep-alive, \tUPGRADE "])
        request.headers = try Self.replaced(request.headers, .upgrade, ["h2c, WebSocket"])
        request.headers = try Self.replaced(request.headers, .webSocketProtocol, ["chat, ,", " superchat,"])
        request.headers = try Self.replaced(request.headers, .webSocketExtensions, ["permessage-deflate"])
        #expect(try Handshake(request, version: .init(major: 1, minor: 1)) == Self.handshake())
    }

    @Test func `each rule that a request breaks is named`() throws {
        let cases: [(Name, [String], Handshake.Error)] = [
            (.host, [], .host), (.host, ["a", "b"], .host), (.host, ["a/b"], .host),
            (.upgrade, [], .upgrade), (.upgrade, ["h2c"], .upgrade), (.connection, ["close"], .connection),
            (.webSocketKey, [], .key), (.webSocketKey, ["YQ=="], .key),
            (.webSocketKey, ["dGhlIHNhbXBsZSBub25jZQ==", "dGhlIHNhbXBsZSBub25jZQ=="], .key),
            (.webSocketVersion, [], .version), (.webSocketVersion, ["8"], .version),
            (.webSocketProtocol, ["chat, chat"], .subprotocol), (.webSocketProtocol, ["a b"], .subprotocol),
        ]
        let version = try IETF.RFC.`9110`.Version(major: 1, minor: 1)
        for (name, values, error) in cases {
            var request: Request = try Self.handshake().request()
            request.headers = try Self.replaced(request.headers, name, values)
            #expect(throws: error) { try Handshake(request, version: version) }
        }
        var request: Request = try Self.handshake().request()
        #expect(throws: Handshake.Error.http) { try Handshake(request, version: .init(major: 1, minor: 0)) }
        request.method = .post
        #expect(throws: Handshake.Error.method) { try Handshake(request, version: version) }
    }

    @Test func `a refused request is answered`() {
        let bad: Response = Handshake.Error.key.response()
        #expect(bad.status.code == 400)
        let version: Response = Handshake.Error.version.response()
        #expect(version.status.code == 426)
        #expect(Self.texts(version.headers) == ["Upgrade: websocket", "Connection: Upgrade", "Sec-WebSocket-Version: 13"])
    }

    @Test func `each rule that an answer breaks is named`() throws {
        let handshake = try Self.handshake()
        let cases: [(Name, [String], Handshake.Error)] = [
            (.upgrade, [], .upgrade), (.upgrade, ["h2c"], .upgrade), (.connection, ["close"], .connection),
            (.webSocketAccept, [], .accept), (.webSocketAccept, ["S3pPLMBiTxaQ9kYGzzhZRbK+xOo="], .accept),
            (.webSocketExtensions, ["permessage-deflate"], .extensions),
            (.webSocketProtocol, ["other"], .subprotocol), (.webSocketProtocol, ["Chat"], .subprotocol),
            (.webSocketProtocol, ["chat", "superchat"], .subprotocol),
        ]
        for (name, values, error) in cases {
            var response: Response = try handshake.response()
            response.headers = try Self.replaced(response.headers, name, values)
            #expect(throws: error) { try handshake.subprotocol(in: response) }
        }
        #expect(throws: Handshake.Error.status(.init(200))) { try handshake.subprotocol(in: Response(status: .init(200))) }
    }

    @Test func `a subprotocol that was not asked for is not given`() throws {
        #expect(throws: Handshake.Error.subprotocol) {
            let _: Response = try Self.handshake().response(subprotocol: IETF.RFC.`9110`.Token("other"))
        }
        #expect(throws: Handshake.Error.subprotocol) { try Self.handshake(["chat", "chat"]) }
    }

    @Test func `a GET request is read from HTTP 1.1 on and not from HTTP 2 or later`() throws {
        let request: Request = try Self.handshake().request()
        for (major, minor) in [(0, 9), (1, 0), (2, 0), (3, 0)] as [(UInt, UInt)] {
            #expect(throws: Handshake.Error.http) { try Handshake(request, version: .init(major: major, minor: minor)) }
        }
        for (major, minor) in [(1, 1), (1, 2)] as [(UInt, UInt)] {
            #expect(try Handshake(request, version: .init(major: major, minor: minor)) == Self.handshake())
        }
    }
}
