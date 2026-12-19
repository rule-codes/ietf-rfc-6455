internal import Byte
public import IETF_RFC_6455

extension IETF.RFC.`6455`.Frame {
    @_disfavoredOverload
    public init(
        opcode: IETF.RFC.`6455`.Opcode,
        mask: IETF.RFC.`6455`.MaskingKey? = nil,
        payload: [UInt8]
    ) throws(IETF.RFC.`6455`.Frame.Error) {
        try self.init(
            opcode: opcode,
            mask: mask,
            payload: payload.map(Byte.init(bitPattern:))
        )
    }

    @_disfavoredOverload
    public static func binary(_ data: [UInt8], mask: IETF.RFC.`6455`.MaskingKey? = nil) throws(IETF.RFC.`6455`.Frame.Error) -> Self {
        try Self(opcode: .binary, mask: mask, payload: data.map(Byte.init(bitPattern:)))
    }
}
