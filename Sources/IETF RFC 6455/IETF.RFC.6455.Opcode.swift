extension IETF.RFC.`6455` {
    public struct Opcode: RawRepresentable, Sendable, Hashable, Codable {
        public let rawValue: UInt8

        public init(rawValue: UInt8) {
            self.rawValue = rawValue & 0x0F
        }

        init(__unchecked: Void, rawValue: UInt8) {
            self.rawValue = rawValue
        }
    }
}

extension IETF.RFC.`6455`.Opcode {
    public static let continuation = Self(__unchecked: (), rawValue: 0x0)

    public static let text = Self(__unchecked: (), rawValue: 0x1)

    public static let binary = Self(__unchecked: (), rawValue: 0x2)

    public static let close = Self(__unchecked: (), rawValue: 0x8)

    public static let ping = Self(__unchecked: (), rawValue: 0x9)

    public static let pong = Self(__unchecked: (), rawValue: 0xA)

    public var isControl: Bool {
        rawValue >= 0x8
    }

    public var isData: Bool {
        rawValue < 0x8
    }

    public var isReserved: Bool {
        switch rawValue {
        case 0x3...0x7, 0xB...0xF:
            return true

        default:
            return false
        }
    }
}

extension IETF.RFC.`6455`.Opcode: CustomStringConvertible {
    public var description: String {
        switch rawValue {
        case 0x0: return "continuation"
        case 0x1: return "text"
        case 0x2: return "binary"
        case 0x8: return "close"
        case 0x9: return "ping"
        case 0xA: return "pong"
        default: return "opcode(0x\(String(rawValue, radix: 16)))"
        }
    }
}

extension IETF.RFC.`6455`.Opcode {
    var bits: UInt8 {
        rawValue
    }
}
