import Byte
import IETF_RFC_6455
import Testing

@Suite struct `IETF.RFC.6455.Handshake.Key Tests` {
    typealias Key = IETF.RFC.`6455`.Handshake.Key

    @Test func `the example of section 1.3 gives its accept value`() throws {
        let key = try #require(Key("dGhlIHNhbXBsZSBub25jZQ=="))
        #expect(key.accept == "s3pPLMBiTxaQ9kYGzzhZRbK+xOo=")
        #expect(Key(nonce: [Byte](utf8: "the sample nonce")) == key)
    }

    @Test func `a key is sixteen bytes in Base64`() {
        for text in ["", "dGhlIHNhbXBsZSBub25jZQ", "dGhlIHNhbXBsZSBub25j", "dGhlIHNhbXBsZSBub25jZWE=", "dGhl IHNhbXBsZSBub25jZQ==", "????"] {
            #expect(Key(text) == nil)
        }
        #expect(Key(nonce: []) == nil)
    }
}
