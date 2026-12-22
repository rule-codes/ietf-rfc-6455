import Byte
import Foundation
import IETF_RFC_6455
import Testing

@Suite struct `IETF.RFC.6455.MaskingKey Tests` {
    let key = IETF.RFC.`6455`.MaskingKey(0x37, 0xFA, 0x21, 0x3D)

    @Test func `a key is made from exactly four bytes`() {
        #expect(IETF.RFC.`6455`.MaskingKey(bytes: [0x37, 0xFA, 0x21, 0x3D]) == key)
        #expect(IETF.RFC.`6455`.MaskingKey(bytes: [0x37, 0xFA, 0x21]) == nil)
        #expect(key.array == [0x37, 0xFA, 0x21, 0x3D])
    }

    @Test func `masking the RFC's Hello gives the RFC's masked bytes`() {
        let hello: [UInt8] = Array("Hello".utf8)

        #expect(key.applying(to: hello) == [0x7F, 0x9F, 0x4D, 0x51, 0x58])
        #expect(key.applying(to: key.applying(to: hello)) == hello)
    }

    @Test func `equal keys hash alike and keys that differ in one byte are not equal`() {
        let others = [
            IETF.RFC.`6455`.MaskingKey(0, 0xFA, 0x21, 0x3D), IETF.RFC.`6455`.MaskingKey(0x37, 0, 0x21, 0x3D),
            IETF.RFC.`6455`.MaskingKey(0x37, 0xFA, 0, 0x3D), IETF.RFC.`6455`.MaskingKey(0x37, 0xFA, 0x21, 0),
        ]

        #expect(!others.contains(key))
        #expect(Set(others + [key, IETF.RFC.`6455`.MaskingKey(value: 0x37FA_213D)]).count == 5)
    }

    @Test func `a key is coded as its four bytes in one number`() throws {
        let data = try JSONEncoder().encode(key)

        #expect(String(decoding: data, as: UTF8.self) == "939139389")
        #expect(try JSONDecoder().decode(IETF.RFC.`6455`.MaskingKey.self, from: data) == key)
    }
}
