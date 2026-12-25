#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_6455
    import Testing

    extension Allocations {
        @Test
        func `Message.frames(maximum:mask:) makes the payload and the frames`() {
            let message = IETF.RFC.`6455`.Message.text("hello")
            Self.record("IETF.RFC.`6455`.Message.frames(maximum:mask:)", expected: 2) {
                Benchmark.consume(message.frames(mask: { nil }))
            }
        }
    }
#endif
