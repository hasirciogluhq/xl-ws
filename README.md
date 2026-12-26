# xl-ws

WebSocket (RFC 6455) for [xlang](https://github.com/hasirciogluhq/xlang), client and server, with permessage-deflate
(RFC 7692). It runs over any byte stream (`ByteStream` of xl-http) and opens no sockets of its own.

- Conformance: [docs/conformance.md](docs/conformance.md)
- Security: [docs/security.md](docs/security.md)

## Install

```toml
[dependencies]
"github.com/hasirciogluhq/xl-ws" = "v0.3.0"
```

## Server

```xl
from "github.com/hasirciogluhq/xl-http" import ServerConnection
from "github.com/hasirciogluhq/xl-ws" import serverOptions, acceptUpgrade, settings, Message

local http = ServerConnection(stream)                   // any ByteStream
local request = http.readRequest().unwrap().unwrap()
local options = serverOptions()
local opened = acceptUpgrade(&http, &request, &options).unwrap()
local socket = opened.socket(settings())
while true {
    local got = socket.receive()
    if got.isErr() { break }
    switch got.unwrap() {
        case Message.Text(text) { socket.sendText(&text) }
        case Message.Binary(data) { socket.sendBinary(&data) }
        case Message.Close(_) { break }
        case Message.Ping, Message.Pong { }
    }
}
```

## Client

```xl
local http = ClientConnection(stream)                   // connected to the host of the URL
local url = Url.parse("http://example.com/chat").unwrap()   // use http and https for ws and wss
local options = clientOptions()
local opened = connectUpgrade(&http, &url, &options).unwrap()
local socket = opened.socket(settings())
```

## Lifetime

The stream under the HTTP connection must outlive the `Opened` value, and the `Opened` value must outlive the socket made
from it. Each borrows the one before. One fiber or thread uses a socket at a time.

## API

```
acceptUpgrade(server, request, options [, allowOrigin]) -> Result<Opened, WsError>
connectUpgrade(client, url, options) -> Result<Opened, WsError>
serverOptions() -> ServerOptions { protocols, compression }
clientOptions() -> ClientOptions { protocols, origin, compression }
Opened { protocol, deflate }.socket(limits) -> WebSocket

WebSocket(stream, role, limits, deflate)
  receive() -> Result<Message, WsError>                 Text, Binary, Ping, Pong, Close
  nextMessage() -> Result<Kind, WsError>                then
  read(out, max) -> Result<usize, WsError>              0 at the end of the message
  sendText(text), sendBinary(data), sendPart(kind, part, last)
  ping(payload), pong(payload), close(code, reason)
  isOpen(), isClosed(), peerClose(), framesReceived()
  receiving()                                           a data message has started and not ended
describe(error), closeCodeFor(error)
```

For another HTTP version the handshake rules are public and take plain values: `hello`, `acceptHello`, `offer`,
`answer`, `checkAnswer`, `sameOrigin`, `newKey`, `acceptKey`.

Over HTTP/2 or HTTP/3, a server reads an Extended CONNECT with `helloOfConnect(request)`, passes it to `acceptHello`,
answers with a 2xx and runs `WebSocket(tunnel, Role.Server, limits, welcome.agreed.deflate)` on the `h2Tunnel` or
`h3Tunnel` of xl-http. [xl-web](https://github.com/hasirciogluhq/xl-web) does this for HTTP/2.

## Limits and errors

`settings()` gives `maxMessage` 16 MiB, `maxFrame` 16 MiB and `maxStreamed` 1 GiB (for messages read with
`nextMessage` and `read`). For a compressed message the limit holds before and after decompression.

After a protocol error the close frame is sent and the socket is closed. A `WsError.Io` from a read, such as a timeout,
loses nothing: call again. A failed write ends the connection.

## Heartbeat and closing

There are no timers. Set a read timeout on your stream; on a timeout call `ping`, and give up when `framesReceived()`
has not grown since the last one. After `close`, go on calling `receive` until `Message.Close`, with a timeout for a peer
that never answers. Then close your stream.

## Compression

Off by default. Set `options.compression = Option.Some(compression())` on either side. Messages share a window in both
directions unless `noContextTakeover` is set or the peer asks for it. A connection that has compressed a message keeps
about 400 KiB for it, and one that has received a compressed message about 40 KiB. The codec is
[xl-compress](https://github.com/hasirciogluhq/xl-compress).

## Modules

| File | Holds |
|---|---|
| `src/index.xl` | The public names; import only this |
| `src/socket.xl` | `WebSocket`: connection state, messages, close |
| `src/reader.xl`, `src/writer.xl` | Frames in and out of the stream, reused buffers |
| `src/io.xl` | The only caller of `ByteStream` |
| `src/frame.xl`, `src/close.xl`, `src/utf8.xl`, `src/text.xl` | Pure parsing and serializing |
| `src/extensions.xl`, `src/deflate.xl` | permessage-deflate: negotiation and data |
| `src/handshake.xl` | Rules of the opening handshake |
| `src/http.xl` | The handshake over xl-http connections |
| `src/error.xl` | `WsError` |

## Development

`test/run.sh` runs the tests at `-O0`, `-O2` and `-O3` and builds the programs outside `src`. `xl run -O3 bench/bench.xl`
measures the hot paths. `test/autobahn/` has echo adapters for the Autobahn test suite:

```sh
cd test/autobahn && xl pkg install
xl run -O3 -M github.com/hasirciogluhq/xl-ws=../../src server.xl    # port 9002
docker run --rm -v "$PWD/config:/config" -v "$PWD/reports:/reports" crossbario/autobahn-testsuite \
    wstest -m fuzzingclient -s /config/fuzzingclient.json
```

The last results are in [docs/conformance.md](docs/conformance.md#autobahn-test-suite).

## License

Apache 2.0, see [LICENSE](LICENSE).
