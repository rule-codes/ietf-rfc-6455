internal import Byte

extension IETF.RFC.`6455`.Message.Reader {
    struct Text {
        private var missing = 0
        private var allowed: ClosedRange<UInt8> = 0x80...0xBF
    }
}

extension IETF.RFC.`6455`.Message.Reader.Text {
    var isComplete: Bool { missing == 0 }

    mutating func append(_ bytes: [Byte]) -> Bool {
        for byte in bytes {
            guard append(byte.bitPattern) else { return false }
        }
        return true
    }

    private mutating func append(_ byte: UInt8) -> Bool {
        guard missing == 0 else {
            guard allowed.contains(byte) else { return false }
            missing -= 1
            allowed = 0x80...0xBF
            return true
        }
        switch byte {
        case 0x00...0x7F: return true
        case 0xC2...0xDF: missing = 1
        case 0xE0...0xEF: missing = 2
        case 0xF0...0xF4: missing = 3
        default: return false
        }
        allowed =
            switch byte {
            case 0xE0: 0xA0...0xBF
            case 0xED: 0x80...0x9F
            case 0xF0: 0x90...0xBF
            case 0xF4: 0x80...0x8F
            default: 0x80...0xBF
            }
        return true
    }
}
