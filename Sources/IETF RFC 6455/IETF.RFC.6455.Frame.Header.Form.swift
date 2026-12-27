extension IETF.RFC.`6455`.Frame.Header {
    // SOURCE: RFC 6455, section 5.2
    enum Form: Hashable, Sendable {
        case short
        case medium
        case long
    }
}

extension IETF.RFC.`6455`.Frame.Header.Form {
    init(minimal length: UInt64) {
        switch length {
        case ...125: self = .short
        case ...0xFFFF: self = .medium
        default: self = .long
        }
    }

    func size(isMasked: Bool) -> Int {
        switch self {
        case .short: isMasked ? 6 : 2
        case .medium: isMasked ? 8 : 4
        case .long: isMasked ? 14 : 10
        }
    }

    var shifts: StrideThrough<Int> {
        switch self {
        case .short: stride(from: -8, through: 0, by: -8)
        case .medium: stride(from: 8, through: 0, by: -8)
        case .long: stride(from: 56, through: 0, by: -8)
        }
    }
}
