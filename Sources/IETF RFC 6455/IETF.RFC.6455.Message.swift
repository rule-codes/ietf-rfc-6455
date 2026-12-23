public import Byte

extension IETF.RFC.`6455` {
    public enum Message: Hashable, Sendable {
        case text(String)
        case binary([Byte])
    }
}

extension IETF.RFC.`6455`.Message {
    public func frames(
        maximum: UInt64 = .max,
        mask: () -> IETF.RFC.`6455`.MaskingKey? = { nil }
    ) -> [IETF.RFC.`6455`.Frame] {
        let (opcode, payload): (IETF.RFC.`6455`.Opcode, [Byte]) =
            switch self {
            case .text(let text): (.text, [Byte](utf8: text))
            case .binary(let bytes): (.binary, bytes)
            }
        let size = max(1, Int(clamping: maximum))
        guard payload.count > size else {
            return [IETF.RFC.`6455`.Frame(part: payload, opcode: opcode, fin: true, mask: mask())]
        }
        return stride(from: 0, to: payload.count, by: size).map { start in
            let end = payload.count - start > size ? start + size : payload.count
            return IETF.RFC.`6455`.Frame(
                part: Array(payload[start..<end]),
                opcode: start == 0 ? opcode : .continuation,
                fin: end == payload.count,
                mask: mask()
            )
        }
    }
}
