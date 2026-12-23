public import IETF_RFC_9110

extension IETF.RFC.`9110`.Field.Name {
    public static var webSocketKey: Self { Self(unchecked: "Sec-WebSocket-Key") }

    public static var webSocketAccept: Self { Self(unchecked: "Sec-WebSocket-Accept") }

    public static var webSocketVersion: Self { Self(unchecked: "Sec-WebSocket-Version") }

    public static var webSocketProtocol: Self { Self(unchecked: "Sec-WebSocket-Protocol") }

    public static var webSocketExtensions: Self { Self(unchecked: "Sec-WebSocket-Extensions") }
}

extension IETF.RFC.`9110`.Field.Value {
    static var webSocketVersion: Self { Self(unchecked: "13") }
}

extension IETF.RFC.`9110`.Field {
    static var upgrade: Self { Self(name: .upgrade, value: Value(unchecked: "websocket")) }

    static var connection: Self { Self(name: .connection, value: Value(unchecked: "Upgrade")) }
}

extension IETF.RFC.`9110`.Message.Headers {
    func members(_ name: IETF.RFC.`9110`.Field.Name) -> [String] {
        self[name].flatMap { value in
            value.text.split(separator: ",").compactMap { part in
                let member = part.drop(while: Self.isSpace)
                guard let last = member.lastIndex(where: { !Self.isSpace($0) }) else { return nil }
                return String(member[...last])
            }
        }
    }

    func holds(_ member: String, in name: IETF.RFC.`9110`.Field.Name) -> Bool {
        members(name).contains { $0.lowercased() == member }
    }

    func single(_ name: IETF.RFC.`9110`.Field.Name) -> String? {
        let values = self[name]
        return values.count == 1 ? values[0].text : nil
    }

    private static func isSpace(_ character: Character) -> Bool { character == " " || character == "\t" }
}
