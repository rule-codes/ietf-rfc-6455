#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import IETF_RFC_6455
    import IETF_RFC_9110
    import Testing

    extension Allocations {
        static func handshake() throws -> IETF.RFC.`6455`.Handshake {
            let key = try #require(IETF.RFC.`6455`.Handshake.Key(nonce: [Byte](repeating: Byte(bitPattern: 0), count: 16)))
            return try IETF.RFC.`6455`.Handshake(
                target: IETF.RFC.`9110`.Target(unchecked: "/chat"),
                host: try IETF.RFC.`9110`.Host("example.com"),
                key: key
            )
        }

        @Test
        func `Handshake.init(target:host:key:origin:subprotocols:) keeps what it is given`() throws {
            let handshake = try Self.handshake()
            Self.record("IETF.RFC.`6455`.Handshake.init(target:host:key:origin:subprotocols:)", expected: 0) {
                do {
                    Benchmark.consume(try IETF.RFC.`6455`.Handshake(target: handshake.target, host: handshake.host, key: handshake.key))
                } catch {}
            }
        }

        @Test
        func `Handshake.request(of:) makes the headers`() throws {
            let handshake = try Self.handshake()
            Self.record("IETF.RFC.`6455`.Handshake.request(of:)", expected: 4) { Benchmark.consume(handshake.request()) }
        }

        @Test
        func `Handshake.response(subprotocol:of:) makes the accept value and the headers`() throws {
            let handshake = try Self.handshake()
            Self.record("IETF.RFC.`6455`.Handshake.response(subprotocol:of:)", expected: 5) {
                do { Benchmark.consume(try handshake.response()) } catch {}
            }
        }

        @Test
        func `Handshake.subprotocol(in:) checks the accept value`() throws {
            let handshake = try Self.handshake()
            let response: IETF.RFC.`9110`.Message.Response<Never> = try handshake.response()
            Self.record("IETF.RFC.`6455`.Handshake.subprotocol(in:)", expected: 24) {
                do { Benchmark.consume(try handshake.subprotocol(in: response)) } catch {}
            }
        }

        @Test
        func `Handshake.Key.accept makes the digest text`() throws {
            let key = try Self.handshake().key
            Self.record("IETF.RFC.`6455`.Handshake.Key.accept", expected: 4) { Benchmark.consume(key.accept) }
        }
    }
#endif
