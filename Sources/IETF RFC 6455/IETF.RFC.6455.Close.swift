internal import Binary
public import Byte

extension IETF.RFC.`6455` {
    public struct Close: Hashable, Sendable {
        public let code: CloseCode?
        public let reason: String

        public init() {
            self.code = nil
            self.reason = ""
        }

        public init(_ code: CloseCode, reason: String = "") throws(Frame.Error) {
            guard code.isValid else { throw code.invalid }
            let length = reason.utf8.count + 2
            guard length <= Frame.Limits.maxControlPayload else { throw .controlPayloadTooLarge(length) }
            self.code = code
            self.reason = reason
        }

        public init(payload: [Byte]) throws(Violation) {
            guard !payload.isEmpty else {
                self.init()
                return
            }
            guard let value = UInt16(bytes: payload.prefix(2), endianness: .big) else { throw .closeLength }
            let code = CloseCode(rawValue: value)
            guard code.isValid else { throw .closeCode(code) }
            guard let reason = String(validating: payload.dropFirst(2), as: UTF8.self) else { throw .closeReason }
            self.init(code: code, reason: reason)
        }

        private init(code: CloseCode, reason: String) {
            self.code = code
            self.reason = reason
        }
    }
}

extension IETF.RFC.`6455`.Close {
    public func frame(mask: IETF.RFC.`6455`.MaskingKey? = nil) -> IETF.RFC.`6455`.Frame {
        var payload: [Byte] = []
        if let code {
            payload.reserveCapacity(2 + reason.utf8.count)
            IETF.RFC.`6455`.CloseCode.serialize(code, into: &payload)
            payload.append(contentsOf: reason.utf8.lazy.map(Byte.init(bitPattern:)))
        }
        return IETF.RFC.`6455`.Frame(part: payload, opcode: .close, fin: true, mask: mask)
    }
}
