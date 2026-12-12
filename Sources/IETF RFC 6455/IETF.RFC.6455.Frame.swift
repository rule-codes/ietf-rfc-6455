public import Binary
public import Byte

extension IETF.RFC.`6455` {
    public struct Frame: Sendable, Hashable {
        public let fin: Bool

        public let rsv1: Bool

        public let rsv2: Bool

        public let rsv3: Bool

        public let opcode: Opcode

        public let mask: MaskingKey?

        public let payload: [Byte]

        public init(
            fin: Bool = true,
            rsv1: Bool = false,
            rsv2: Bool = false,
            rsv3: Bool = false,
            opcode: Opcode,
            mask: MaskingKey? = nil,
            payload: [Byte]
        ) throws(Error) {
            if opcode.isReserved {
                throw Error.reservedOpcode(opcode.rawValue)
            }

            if opcode.isControl && !fin {
                throw Error.controlFrameMustBeFinal
            }

            if opcode.isControl && payload.count > Limits.maxControlPayload {
                throw Error.controlPayloadTooLarge(payload.count)
            }

            self.fin = fin
            self.rsv1 = rsv1
            self.rsv2 = rsv2
            self.rsv3 = rsv3
            self.opcode = opcode
            self.mask = mask
            self.payload = payload
        }

        init(
            __unchecked: Void,
            fin: Bool,
            rsv1: Bool,
            rsv2: Bool,
            rsv3: Bool,
            opcode: Opcode,
            mask: MaskingKey?,
            payload: [Byte]
        ) {
            self.fin = fin
            self.rsv1 = rsv1
            self.rsv2 = rsv2
            self.rsv3 = rsv3
            self.opcode = opcode
            self.mask = mask
            self.payload = payload
        }
    }
}

extension IETF.RFC.`6455`.Frame: Binary.Serializable {
    public static func serialize<Buffer: RangeReplaceableCollection>(
        _ frame: Self,
        into buffer: inout Buffer
    ) where Buffer.Element == Byte {
        buffer.reserveCapacity(buffer.count + 14 + frame.payload.count)
        var byte0: UInt8 = frame.opcode.bits
        if frame.fin { byte0 |= 0x80 }
        if frame.rsv1 { byte0 |= 0x40 }
        if frame.rsv2 { byte0 |= 0x20 }
        if frame.rsv3 { byte0 |= 0x10 }
        buffer.append(Byte(byte0))

        let masked = frame.mask != nil
        var byte1: UInt8 = masked ? 0x80 : 0

        let payloadLength = frame.payload.count
        if payloadLength < 126 {
            byte1 |= UInt8(payloadLength)
            buffer.append(Byte(byte1))
        } else if payloadLength <= 65535 {
            byte1 |= 126
            buffer.append(Byte(byte1))
            buffer.append(UInt16(payloadLength), endianness: .big)
        } else {
            byte1 |= 127
            buffer.append(Byte(byte1))
            buffer.append(UInt64(payloadLength), endianness: .big)
        }

        if let mask = frame.mask {
            buffer.append(Byte(mask.bytes.0))
            buffer.append(Byte(mask.bytes.1))
            buffer.append(Byte(mask.bytes.2))
            buffer.append(Byte(mask.bytes.3))

            for (offset, byte) in frame.payload.enumerated() {
                buffer.append(Byte(bitPattern: byte.bitPattern ^ mask.byte(at: UInt64(offset))))
            }
        } else {
            buffer.append(contentsOf: frame.payload)
        }
    }
}

extension IETF.RFC.`6455`.Frame {
    public static func text(_ text: String, mask: IETF.RFC.`6455`.MaskingKey? = nil) throws(Error) -> Self {
        try Self(opcode: .text, mask: mask, payload: text.utf8.map(Byte.init(bitPattern:)))
    }

    public static func binary(_ data: [Byte], mask: IETF.RFC.`6455`.MaskingKey? = nil) throws(Error) -> Self {
        try Self(opcode: .binary, mask: mask, payload: data)
    }

    public static func ping(_ data: [Byte] = [], mask: IETF.RFC.`6455`.MaskingKey? = nil) throws(Error) -> Self {
        try Self(opcode: .ping, mask: mask, payload: data)
    }

    public static func pong(_ data: [Byte] = [], mask: IETF.RFC.`6455`.MaskingKey? = nil) throws(Error) -> Self {
        try Self(opcode: .pong, mask: mask, payload: data)
    }

    public static func close(
        code: IETF.RFC.`6455`.CloseCode = .normalClosure,
        reason: String = "",
        mask: IETF.RFC.`6455`.MaskingKey? = nil
    ) throws(Error) -> Self {
        guard code.isValid else {
            throw code.invalid
        }
        var payload: [Byte] = []
        payload.reserveCapacity(2 + reason.utf8.count)
        IETF.RFC.`6455`.CloseCode.serialize(code, into: &payload)
        payload.append(contentsOf: reason.utf8.lazy.map(Byte.init(bitPattern:)))
        return try Self(opcode: .close, mask: mask, payload: payload)
    }
}
