# ietf-rfc-6455

An independent implementation of IETF RFC 6455. Not affiliated with, endorsed by or certified by the IETF.

Use this package when you need to build WebSocket frames and write them in RFC 6455 wire format.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/ietf-rfc-6455", branch: "main")`
- `.product(name: "IETF RFC 6455", package: "ietf-rfc-6455")`
- `.product(name: "IETF RFC 6455 Standard Library Integration", package: "ietf-rfc-6455")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `IETF RFC 6455` (library)
- `IETF RFC 6455 Standard Library Integration` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### IETF_RFC_6455

- `IETF.RFC.6455` (enum)
- `IETF.RFC.6455.Close` (struct)
- `IETF.RFC.6455.CloseCode` (struct)
- `IETF.RFC.6455.Closing` (struct)
- `IETF.RFC.6455.Closing.Error` (enum)
- `IETF.RFC.6455.Closing.State` (enum)
- `IETF.RFC.6455.Event` (enum)
- `IETF.RFC.6455.Frame` (struct)
- `IETF.RFC.6455.Frame.Error` (enum)
- `IETF.RFC.6455.Frame.Header` (struct)
- `IETF.RFC.6455.Frame.Limits` (enum)
- `IETF.RFC.6455.Frame.Reader` (struct)
- `IETF.RFC.6455.Frame.Reserved` (struct)
- `IETF.RFC.6455.Handshake` (struct)
- `IETF.RFC.6455.Handshake.Error` (enum)
- `IETF.RFC.6455.Handshake.Key` (struct)
- `IETF.RFC.6455.MaskingKey` (struct)
- `IETF.RFC.6455.Message` (enum)
- `IETF.RFC.6455.Message.Reader` (struct)
- `IETF.RFC.6455.Opcode` (struct)
- `IETF.RFC.6455.Role` (enum)
- `IETF.RFC.6455.Violation` (enum)
