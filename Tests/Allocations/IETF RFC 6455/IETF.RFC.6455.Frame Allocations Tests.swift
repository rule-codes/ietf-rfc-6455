#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import IETF_RFC_6455
    import Testing

    extension Allocations {
        @Test
        func `Frame.text(_:mask:) makes its payload`() {
            Self.record("IETF.RFC.`6455`.Frame.text(_:mask:)", expected: 1) {
                do { Benchmark.consume(try IETF.RFC.`6455`.Frame.text("hello", mask: nil)) } catch {}
            }
        }

        @Test
        func `Frame.close(code:reason:mask:) makes its payload`() {
            Self.record("IETF.RFC.`6455`.Frame.close(code:reason:mask:)", expected: 1) {
                do { Benchmark.consume(try IETF.RFC.`6455`.Frame.close(code: .normalClosure, reason: "bye", mask: nil)) } catch {}
            }
        }

        @Test
        func `Frame.serialize(_:into:) grows a new buffer once`() throws {
            let frame = try IETF.RFC.`6455`.Frame.text("hello", mask: IETF.RFC.`6455`.MaskingKey(1, 2, 3, 4))
            Self.record("IETF.RFC.`6455`.Frame.serialize(_:into:)", expected: 1) {
                var buffer: [Byte] = []
                IETF.RFC.`6455`.Frame.serialize(frame, into: &buffer)
                Benchmark.consume(buffer)
            }
        }
    }
#endif
