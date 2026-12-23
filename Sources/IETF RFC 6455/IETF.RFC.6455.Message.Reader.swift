internal import Byte

extension IETF.RFC.`6455`.Message {
    public struct Reader: Sendable {
        public let maximum: UInt64
        private var opcode: IETF.RFC.`6455`.Opcode?
        private var data: [Byte] = []
        private var text = Text()
        private var closed = false
        private var violation: IETF.RFC.`6455`.Violation?

        public init(maximum: UInt64) {
            self.maximum = maximum
        }
    }
}

extension IETF.RFC.`6455`.Message.Reader {
    public mutating func read(_ frame: IETF.RFC.`6455`.Frame) throws(IETF.RFC.`6455`.Violation) -> IETF.RFC.`6455`.Event? {
        if let violation { throw violation }
        guard !closed else { return nil }
        do throws(IETF.RFC.`6455`.Violation) {
            return try event(frame)
        } catch {
            violation = error
            data = []
            throw error
        }
    }

    private mutating func event(_ frame: IETF.RFC.`6455`.Frame) throws(IETF.RFC.`6455`.Violation) -> IETF.RFC.`6455`.Event? {
        switch frame.opcode {
        case .ping: return .ping(frame.payload)

        case .pong: return .pong(frame.payload)

        case .close:
            let close = try IETF.RFC.`6455`.Close(payload: frame.payload)
            closed = true
            data = []
            return .close(close)

        case .continuation:
            guard let opcode else { throw .continuation }
            return try message(frame, opcode)

        default:
            guard opcode == nil else { throw .interleaved }
            opcode = frame.opcode
            return try message(frame, frame.opcode)
        }
    }

    private mutating func message(
        _ frame: IETF.RFC.`6455`.Frame,
        _ opcode: IETF.RFC.`6455`.Opcode
    ) throws(IETF.RFC.`6455`.Violation) -> IETF.RFC.`6455`.Event? {
        let length = UInt64(data.count) + UInt64(frame.payload.count)
        guard length <= maximum else { throw .messageLength(length) }
        if opcode == .text {
            guard text.append(frame.payload), text.isComplete || !frame.fin else { throw .text }
        }
        if data.isEmpty { data = frame.payload } else { data.append(contentsOf: frame.payload) }
        guard frame.fin else { return nil }
        let bytes = data
        data = []
        self.opcode = nil
        return .message(opcode == .text ? .text(String(decoding: bytes, as: UTF8.self)) : .binary(bytes))
    }
}
