public import IETF_RFC_9110

extension IETF.RFC.`6455` {
    public struct Handshake: Hashable, Sendable {
        public let target: IETF.RFC.`9110`.Target
        public let host: IETF.RFC.`9110`.Host
        public let key: Key
        public let origin: IETF.RFC.`9110`.Field.Value?
        public let subprotocols: [IETF.RFC.`9110`.Token]

        public init(
            target: IETF.RFC.`9110`.Target,
            host: IETF.RFC.`9110`.Host,
            key: Key,
            origin: IETF.RFC.`9110`.Field.Value? = nil,
            subprotocols: [IETF.RFC.`9110`.Token] = []
        ) throws(Error) {
            guard Set(subprotocols).count == subprotocols.count else { throw .subprotocol }
            self.target = target
            self.host = host
            self.key = key
            self.origin = origin
            self.subprotocols = subprotocols
        }
    }
}
