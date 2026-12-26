import Byte
import IETF_RFC_6455
import Testing

@Suite struct `IETF.RFC.6455.Frame.Header Tests` {
    typealias Header = IETF.RFC.`6455`.Frame.Header

    static func bytes(_ values: [UInt8]) -> [Byte] { values.map(Byte.init(bitPattern:)) }

    @Test func `the header of a masked example of section 5.7 is read before its payload`() throws {
        let header = try #require(Header(reading: Self.bytes([0x81, 0x85, 0x37, 0xFA])))
        #expect(header.fin)
        #expect(header.opcode == .text)
        #expect(header.isMasked)
        #expect(header.length == 5)
        #expect(header.count == 2)
        #expect(header.size == 6)
    }

    @Test(arguments: [0, 1, 125, 126, 65535, 65536] as [UInt64])
    func `a written header is read back, and not before its length is whole`(length: UInt64) throws {
        var wire: [Byte] = []
        Header.write(fin: false, reserved: .rsv1, opcode: .binary, mask: nil, length: length) { wire.append($0) }
        #expect(wire.count == Header.size(length: length, mask: nil))
        let header = try #require(Header(reading: wire))
        #expect(header.length == length)
        #expect(header.reserved == .rsv1)
        #expect(!header.fin)
        #expect(header.isMinimal)
        #expect(header.first == wire[0])
        #expect(Header(reading: wire.dropLast()) == nil)
    }

    @Test func `a length in more octets than it needs, a reserved opcode and reserved bits are read`() throws {
        let header = try #require(Header(reading: Self.bytes([0xF3, 0x7E, 0x00, 0x05])))
        #expect(!header.isMinimal)
        #expect(header.opcode.isReserved)
        #expect(header.reserved == [.rsv1, .rsv2, .rsv3])
        #expect(header.length == 5)
    }
}
