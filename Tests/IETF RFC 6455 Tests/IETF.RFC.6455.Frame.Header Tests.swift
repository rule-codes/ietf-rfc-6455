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
        let written = Header(fin: false, reserved: .rsv1, opcode: .binary, length: length)
        written.write { wire.append($0) }
        #expect(wire.count == written.size)
        let header = try #require(Header(reading: wire))
        #expect(header.length == length)
        #expect(header.reserved == .rsv1)
        #expect(!header.fin)
        #expect(header.isMinimal)
        #expect(header.first == wire[0])
        #expect(header == written)
        #expect(Header(reading: wire.dropLast()) == nil)
    }

    @Test func `a length in more octets than it needs, a reserved opcode and reserved bits are read`() throws {
        let header = try #require(Header(reading: Self.bytes([0xF3, 0x7E, 0x00, 0x05])))
        #expect(!header.isMinimal)
        #expect(header.opcode.isReserved)
        #expect(header.reserved == [.rsv1, .rsv2, .rsv3])
        #expect(header.length == 5)
    }

    @Test func `a masked header is written without its key, which it counts`() throws {
        let header = Header(opcode: .text, isMasked: true, length: 5)
        var wire: [Byte] = []
        header.write { wire.append($0) }
        #expect(wire == Self.bytes([0x81, 0x85]))
        #expect(header.size == 6)
    }

    @Test func `a header read with a longer length form than it needs is written as it was read`() throws {
        let octets = Self.bytes([0x82, 0x7E, 0x00, 0x05])
        let header = try #require(Header(reading: octets))
        var wire: [Byte] = []
        header.write { wire.append($0) }
        #expect(wire == octets)
    }

    @Test func `a masking key adds four bytes to a header of each length form`() {
        let lengths: [UInt64] = [125, 126, 65535, 65536]
        #expect(lengths.map { Header(opcode: .binary, length: $0).size } == [2, 4, 4, 10])
        #expect(lengths.map { Header(opcode: .binary, isMasked: true, length: $0).size } == [6, 8, 8, 14])
        #expect(lengths.map { Header(opcode: .binary, isMasked: true, length: $0).count } == [2, 4, 4, 10])
    }
}
