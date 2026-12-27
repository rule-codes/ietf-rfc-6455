import Byte
import IETF_RFC_6455
import Testing

@Suite struct `IETF.RFC.6455.Frame.Reader Tests` {
    typealias Frame = IETF.RFC.`6455`.Frame
    typealias Violation = IETF.RFC.`6455`.Violation

    static let key = IETF.RFC.`6455`.MaskingKey(0x37, 0xFA, 0x21, 0x3D)

    static func bytes(_ values: [UInt8]) -> [Byte] { values.map(Byte.init(bitPattern:)) }

    static func wire(_ frame: Frame) -> [Byte] {
        var bytes: [Byte] = []
        Frame.serialize(frame, into: &bytes)
        return bytes
    }

    static func read(
        _ values: [UInt8],
        _ role: IETF.RFC.`6455`.Role = .client,
        maximum: UInt64 = 1 << 20
    ) throws(Violation) -> Frame? {
        var reader = Frame.Reader(role: role, maximum: maximum)
        reader.append(bytes(values))
        return try reader.next()
    }

    @Test func `the examples of section 5.7 are read`() throws {
        let hello: [UInt8] = [0x48, 0x65, 0x6C, 0x6C, 0x6F]
        #expect(try Self.read([0x81, 0x05] + hello) == Frame.text("Hello"))
        #expect(
            try Self.read([0x81, 0x85, 0x37, 0xFA, 0x21, 0x3D, 0x7F, 0x9F, 0x4D, 0x51, 0x58], .server)
                == Frame.text("Hello", mask: Self.key)
        )
        #expect(try Self.read([0x01, 0x03, 0x48, 0x65, 0x6C]) == Frame(fin: false, opcode: .text, payload: Self.bytes([0x48, 0x65, 0x6C])))
        #expect(try Self.read([0x80, 0x02, 0x6C, 0x6F]) == Frame(opcode: .continuation, payload: Self.bytes([0x6C, 0x6F])))
        #expect(try Self.read([0x89, 0x05] + hello) == Frame.ping(Self.bytes(hello)))
        #expect(
            try Self.read([0x8A, 0x85, 0x37, 0xFA, 0x21, 0x3D, 0x7F, 0x9F, 0x4D, 0x51, 0x58], .server)
                == Frame.pong(Self.bytes(hello), mask: Self.key)
        )
        let short = [UInt8](repeating: 7, count: 256)
        #expect(try Self.read([0x82, 0x7E, 0x01, 0x00] + short) == Frame.binary(Self.bytes(short)))
        let long = [UInt8](repeating: 9, count: 65536)
        #expect(try Self.read([0x82, 0x7F, 0, 0, 0, 0, 0, 1, 0, 0] + long) == Frame.binary(Self.bytes(long)))
    }

    @Test(arguments: [0, 1, 125, 126, 127, 300, 65535, 65536])
    func `a frame cut at any byte is read once it is whole`(count: Int) throws {
        for (role, mask) in [(IETF.RFC.`6455`.Role.client, nil), (.server, Self.key)] as [(IETF.RFC.`6455`.Role, IETF.RFC.`6455`.MaskingKey?)] {
            let frame = try Frame.binary((0..<count).map { Byte(bitPattern: UInt8(truncatingIfNeeded: $0)) }, mask: mask)
            let wire = Self.wire(frame)
            for cut in count < 1000 ? Array(0..<wire.count) : [0, 1, 2, 3, 9, 10, 13, 14, wire.dropLast().count] {
                var reader = Frame.Reader(role: role, maximum: 65536)
                reader.append(wire[..<cut])
                #expect(try reader.next() == nil)
                reader.append(wire[cut...])
                #expect(try reader.next() == frame)
                #expect(try reader.next() == nil)
            }
        }
    }

    @Test func `frames that come byte by byte or all at once are the same`() throws {
        let frames = try (0..<40).map { try Frame.binary([Byte](repeating: Byte(bitPattern: UInt8($0)), count: $0 * 7)) }
        let wire = frames.flatMap(Self.wire)
        for size in [1, 3, 100, wire.count] {
            var reader = Frame.Reader(role: .client, maximum: 1000)
            var read: [Frame] = []
            for start in stride(from: 0, to: wire.count, by: size) {
                reader.append(wire[start..<min(start + size, wire.count)])
                while let frame = try reader.next() { read.append(frame) }
            }
            #expect(read == frames)
        }
    }

    @Test func `each rule that a frame breaks is named with its close code`() {
        let cases: [([UInt8], IETF.RFC.`6455`.Role, Violation)] = [
            ([0xC1], .client, .reservedBits), ([0xA1], .client, .reservedBits), ([0x91], .client, .reservedBits),
            ([0x83], .client, .opcode(.init(rawValue: 3))), ([0x87], .client, .opcode(.init(rawValue: 7))),
            ([0x8B], .client, .opcode(.init(rawValue: 11))), ([0x8F], .client, .opcode(.init(rawValue: 15))),
            ([0x09], .client, .fragmentedControl), ([0x08], .client, .fragmentedControl),
            ([0x89, 0x7E], .client, .controlLength), ([0x88, 0xFF], .server, .controlLength),
            ([0x81, 0x05], .server, .unmasked), ([0x81, 0x85], .client, .masked),
            ([0x82, 0x7E, 0x00, 0x7D], .client, .lengthForm),
            ([0x82, 0x7F, 0, 0, 0, 0, 0, 0, 0xFF, 0xFF], .client, .lengthForm),
            ([0x82, 0x7F, 0x80, 0, 0, 0, 0, 1, 0, 0], .client, .lengthForm),
        ]
        for (bytes, role, violation) in cases {
            #expect(throws: violation) { try Self.read(bytes, role) }
            #expect(violation.code == .protocolError)
        }
    }

    @Test func `a length over the maximum is refused before the payload comes`() throws {
        #expect(throws: Violation.frameLength(11)) { try Self.read([0x82, 0x0B], maximum: 10) }
        #expect(throws: Violation.frameLength(1 << 62)) { try Self.read([0x82, 0x7F, 0x40, 0, 0, 0, 0, 0, 0, 0]) }
        #expect(Violation.frameLength(11).code == .messageTooLarge)
        #expect(try Self.read([0x82, 0x0A], maximum: 10) == nil)
        #expect(try Self.read([0x82, 0x7F, 0x7F, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0], maximum: .max) == nil)
    }

    @Test func `after a broken rule nothing more is read`() throws {
        var reader = Frame.Reader(role: .client, maximum: 10)
        reader.append(Self.bytes([0x81, 0x00, 0xC1]))
        #expect(try reader.next() == Frame.text(""))
        #expect(throws: Violation.reservedBits) { try reader.next() }
        reader.append(Self.bytes([0x81, 0x00]))
        #expect(throws: Violation.reservedBits) { try reader.next() }
    }

    @Test func `claimed reserved bits are carried by the frame and written back`() throws {
        let compressed: [UInt8] = [0xF2, 0x48, 0xCD, 0xC9, 0xC9, 0x07, 0x00]
        var reader = Frame.Reader(role: .client, maximum: 1000, claimed: .rsv1)
        reader.append(Self.bytes([0xC1, 0x07] + compressed))
        let frame = try #require(try reader.next())
        #expect(frame == (try Frame(reserved: .rsv1, opcode: .text, payload: Self.bytes(compressed))))
        #expect(Self.wire(frame) == Self.bytes([0xC1, 0x07] + compressed))
    }

    @Test func `the compressed fragments of RFC 7692 keep the bit on the first only`() throws {
        var reader = Frame.Reader(role: .client, maximum: 1000, claimed: .rsv1)
        reader.append(Self.bytes([0x41, 0x03, 0xF2, 0x48, 0xCD, 0x80, 0x04, 0xC9, 0xC9, 0x07, 0x00]))
        #expect(try reader.next()?.reserved == .rsv1)
        #expect(try reader.next()?.reserved == [])
    }

    @Test(arguments: [Frame.Reserved.rsv1, .rsv2, .rsv3, [.rsv1, .rsv3], [.rsv1, .rsv2, .rsv3]])
    func `a reserved bit is read only when it is claimed`(claimed: Frame.Reserved) throws {
        for bits in stride(from: UInt8(0), through: 0x70, by: 0x10) {
            var reader = Frame.Reader(role: .client, maximum: 10, claimed: claimed)
            reader.append(Self.bytes([0x82 | bits, 0x00]))
            let reserved = Frame.Reserved(rawValue: bits)
            if reserved.isSubset(of: claimed) {
                #expect(try reader.next()?.reserved == reserved)
            } else {
                #expect(throws: Violation.reservedBits) { try reader.next() }
            }
        }
    }

    @Test func `a control frame of 125 bytes is read`() throws {
        let data = [UInt8](repeating: 7, count: 125)
        #expect(try Self.read([0x89, 0x7D] + data) == Frame.ping(Self.bytes(data)))
    }
}
