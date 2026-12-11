import Binary
import Byte

extension IETF.RFC.`6455` {
    public struct CloseCode: RawRepresentable, Sendable, Hashable, Codable, Comparable {
        public let rawValue: UInt16

        public init(rawValue: UInt16) {
            self.rawValue = rawValue
        }

        init(__unchecked: Void, rawValue: UInt16) {
            self.rawValue = rawValue
        }
    }
}

extension IETF.RFC.`6455`.CloseCode {
    public static let normalClosure = Self(__unchecked: (), rawValue: 1000)

    public static let goingAway = Self(__unchecked: (), rawValue: 1001)

    public static let protocolError = Self(__unchecked: (), rawValue: 1002)

    public static let unsupportedData = Self(__unchecked: (), rawValue: 1003)

    public static let noStatusReceived = Self(__unchecked: (), rawValue: 1005)

    public static let abnormalClosure = Self(__unchecked: (), rawValue: 1006)

    public static let invalidPayloadData = Self(__unchecked: (), rawValue: 1007)

    public static let policyViolation = Self(__unchecked: (), rawValue: 1008)

    public static let messageTooLarge = Self(__unchecked: (), rawValue: 1009)

    public static let mandatoryExtension = Self(__unchecked: (), rawValue: 1010)

    public static let internalError = Self(__unchecked: (), rawValue: 1011)

    public static let tlsHandshakeFailed = Self(__unchecked: (), rawValue: 1015)

    public var isValid: Bool {
        switch rawValue {
        case 1005, 1006, 1015:
            return false

        case 0..<1000:
            return false

        case 5000...:
            return false

        default:
            return true
        }
    }

    public var isProtocolDefined: Bool {
        rawValue >= 1000 && rawValue < 3000
    }

    public var isLibraryCode: Bool {
        rawValue >= 3000 && rawValue < 4000
    }

    public var isApplicationCode: Bool {
        rawValue >= 4000 && rawValue < 5000
    }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

extension IETF.RFC.`6455`.CloseCode: CustomStringConvertible {
    public var description: String {
        switch rawValue {
        case 1000: return "normal closure"
        case 1001: return "going away"
        case 1002: return "protocol error"
        case 1003: return "unsupported data"
        case 1005: return "no status received"
        case 1006: return "abnormal closure"
        case 1007: return "invalid payload data"
        case 1008: return "policy violation"
        case 1009: return "message too large"
        case 1010: return "mandatory extension"
        case 1011: return "internal error"
        case 1015: return "TLS handshake failed"
        default: return "close code \(rawValue)"
        }
    }
}

extension IETF.RFC.`6455`.CloseCode {
    static func serialize<Buffer: RangeReplaceableCollection>(
        _ code: Self,
        into buffer: inout Buffer
    ) where Buffer.Element == Byte {
        let value = code.rawValue
        buffer.append(contentsOf: value.bytes(endianness: .big))
    }
}

extension IETF.RFC.`6455`.CloseCode {
    var invalid: IETF.RFC.`6455`.Frame.Error {
        .invalidCloseCode(rawValue)
    }
}
