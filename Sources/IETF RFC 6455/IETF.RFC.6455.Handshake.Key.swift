public import Byte
internal import IETF_RFC_4648
internal import NIST_FIPS_180_4

extension IETF.RFC.`6455`.Handshake {
    public struct Key: Hashable, Sendable {
        public let text: String

        public init?(_ text: String) {
            let strictness = IETF.RFC.`4648`.Strictness(rejectWhitespace: true, rejectNonzeroTrailingBits: false)
            guard let nonce = [Byte](base64Encoded: text, strictness: strictness), nonce.count == 16 else { return nil }
            self.text = text
        }

        public init?(nonce: [Byte]) {
            guard nonce.count == 16 else { return nil }
            self.text = String.base64(nonce)
        }
    }
}

extension IETF.RFC.`6455`.Handshake.Key {
    public var accept: String {
        String.base64(NIST.FIPS.`180-4`.SHA1.digest([Byte](utf8: text + IETF.RFC.`6455`.guid)).bytes)
    }
}
