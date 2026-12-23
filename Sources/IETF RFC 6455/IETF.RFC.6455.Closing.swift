extension IETF.RFC.`6455` {
    public struct Closing: Hashable, Sendable {
        public let role: Role
        public private(set) var sent: Close?
        public private(set) var received: Close?
        public private(set) var ended = false

        public init(role: Role) {
            self.role = role
        }
    }
}

extension IETF.RFC.`6455`.Closing {
    public var state: State {
        switch (sent, received) {
        case _ where ended: .ended
        case (nil, nil): .open
        case (_?, nil): .sent
        case (nil, _?): .received
        case (_?, _?): .finished
        }
    }

    public var answer: IETF.RFC.`6455`.Close? {
        guard state == .received, let received else { return nil }
        guard let code = received.code else { return received }
        do throws(IETF.RFC.`6455`.Frame.Error) { return try IETF.RFC.`6455`.Close(code) } catch { return IETF.RFC.`6455`.Close() }
    }

    public var isClean: Bool { ended && sent != nil && received != nil }

    public var disconnects: Bool { role == .server && state == .finished }

    public var code: IETF.RFC.`6455`.CloseCode? {
        if let received { return received.code ?? .noStatusReceived }
        return ended ? .abnormalClosure : nil
    }
}

extension IETF.RFC.`6455`.Closing {
    public mutating func send(_ close: IETF.RFC.`6455`.Close) throws(Error) {
        guard !ended else { throw .ended }
        guard sent == nil else { throw .sent }
        sent = close
    }

    public mutating func receive(_ close: IETF.RFC.`6455`.Close) throws(Error) {
        guard !ended else { throw .ended }
        guard received == nil else { throw .received }
        received = close
    }

    public mutating func end() {
        ended = true
    }
}
