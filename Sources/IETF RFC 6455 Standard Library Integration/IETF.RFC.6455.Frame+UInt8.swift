internal import Byte
public import IETF_RFC_6455

extension IETF.RFC.`6455`.Frame {
    /// Stdlib-interop forwarder: construction from `[UInt8]` payload.
    @_disfavoredOverload
    public init(
        // swift-linter:disable:next bool public parameter
        // REASON: mirrors the Bool field `fin` of Frame, as Frame.init does; this module cannot store it itself.
        fin: Bool = true,
        // swift-linter:disable:next bool public parameter
        // REASON: mirrors the Bool field `rsv1` of Frame, as Frame.init does; this module cannot store it itself.
        rsv1: Bool = false,
        // swift-linter:disable:next bool public parameter
        // REASON: mirrors the Bool field `rsv2` of Frame, as Frame.init does; this module cannot store it itself.
        rsv2: Bool = false,
        // swift-linter:disable:next bool public parameter
        // REASON: mirrors the Bool field `rsv3` of Frame, as Frame.init does; this module cannot store it itself.
        rsv3: Bool = false,
        opcode: IETF.RFC.`6455`.Opcode,
        mask: IETF.RFC.`6455`.MaskingKey? = nil,
        payload: [UInt8]
    ) throws(IETF.RFC.`6455`.Frame.Error) {
        try self.init(
            fin: fin,
            rsv1: rsv1,
            rsv2: rsv2,
            rsv3: rsv3,
            opcode: opcode,
            mask: mask,
            payload: payload.map(Byte.init(bitPattern:))
        )
    }

    /// Stdlib-interop forwarder: binary frame from `[UInt8]` data.
    @_disfavoredOverload
    public static func binary(_ data: [UInt8], mask: IETF.RFC.`6455`.MaskingKey? = nil) throws(IETF.RFC.`6455`.Frame.Error) -> Self {
        try Self(opcode: .binary, mask: mask, payload: data.map(Byte.init(bitPattern:)))
    }
}
