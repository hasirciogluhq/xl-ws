# Security

Attacks and published advisories of WebSocket libraries, checked against xl-ws. Every test feeds bytes to this code in
memory. A test is named as `file: function` under `src/`. Advisory summaries come from public vulnerability databases;
read the advisory itself before relying on a detail.

## Frames and messages

| Attack or advisory | Applies | Defence | Test |
|---|---|---|---|
| Huge or overflowing length (CVE-2020-27813, gorilla/websocket) | yes | The length is checked by subtraction before any payload is read; nothing is allocated from a declared length | `socket.xl: aHugeDeclaredLengthIsRefusedBeforeAnythingIsAllocated` |
| Length not in its shortest form | yes | Refused | `frame.xl: lengthsMustBeInTheirShortestForm` |
| Endless fragments | yes | `maxMessage` counts all fragments, `maxFrame` each one | `socket.xl: fragmentsMayNotPassTheLimitOfAMessage` |
| Many tiny or empty fragments holding memory (CVE-2026-48779, ws; CVE-2026-140000, CVE-2026-140001, websocket-driver) | yes | Payloads are appended to one buffer; no list of fragments | `socket.xl: endlessEmptyFragmentsUseNoMemory` |
| Ping flood, unbounded pong queue (CVE-2026-140009, ws) | yes | Each pong is written before the next frame is read; there is no queue | `socket.xl: aPingFloodIsAnsweredWithoutAQueue`, `aPeerThatStopsReadingStopsTheReading` |
| Close flood, data after a close (CVE-2026-140002, websocket-driver) | yes | One reply; nothing is processed after the close of the peer | `socket.xl: theCloseOfThePeerIsAnsweredOnce` |
| Limits not applied after a close (CVE-2026-144302, websocket-driver) | yes | The same checks in the closing state | `socket.xl: theLimitsHoldAfterOurClose` |
| Frames in the same packet as the handshake (CVE-2026-144303, websocket-driver) | yes | The bytes xl-http buffered are read first | `http.xl: framesSentWithTheRequestReachTheSocket`, `theClientOpensASocketAndKeepsWhatCameWithTheAnswer` |
| Reserved bits and opcodes | yes | Protocol error, close 1002 | `frame.xl: reservedBitsAndOpcodesAreRefused`; `socket.xl: reservedBitsAndBadOrderFailTheConnection` |
| Fragmented or oversized control frames | yes | Refused at the header | `frame.xl: badControlFramesAreRefused` |
| Wrong masking direction (RFC 6455 section 5.1) | yes | Both directions refused | `socket.xl: aWrongMaskingDirectionFailsTheConnection` |
| Predictable masks (RFC 6455 sections 5.3, 10.3) | yes, client | Keys come from `std/random/entropy`, one per frame | `writer.xl: everyFrameOfAClientHasItsOwnKey` proves that keys differ; that they are unpredictable rests on the source |
| Invalid UTF-8 | yes | Checked as it arrives, across fragments; close 1007 | `socket.xl: invalidUtf8FailsTheConnectionAsSoonAsItIsSeen`; `utf8.xl: itAgreesWithTheStdlibOnEveryShortSequence` |
| Invalid close codes and payloads (RFC 6455 section 7.4) | yes | Refused | `socket.xl: badClosesFailTheConnection`; `close.xl: badClosePayloadsAreRefused` |
| Close reason from uninitialised memory (CVE-2026-45736, ws) | yes | The reason is a `String` with its own length | `close.xl: aCloseReadsBackAsItWasWritten`, `whatMayNotBeSentIsRefused` |

## permessage-deflate

| Attack or advisory | Applies | Defence | Test |
|---|---|---|---|
| Decompression bomb (CVE-2026-54464, CVE-2026-140011, websocket-driver; GO-2026-7150, gobwas) | when negotiated | `maxMessage`, or `maxStreamed` for a message read in pieces, bounds the output of the inflater | `deflate.xl: theLimitIsExactAndABombStopsThere`; `socket.xl: aDecompressionBombClosesWithTooBig`, `aCompressedMessageIsStreamedWithItsOwnLimit` |
| Limit checked on the compressed size only (CVE-2016-10544, uWebSockets) | when negotiated | The limit applies to the compressed and to the decompressed size | same as above |
| Corrupt or cut compressed data | when negotiated | Error and close 1007, never a panic | `deflate.xl: badAndCutDataIsRefused`, `randomBytesNeverCrashTheDecompressor`; `socket.xl: brokenCompressedDataAndCompressedBadTextClose` |
| Compression of secrets next to attacker data (CRIME-like, RFC 7692 section 8) | when negotiated | Off by default. Once on, messages share a window unless `noContextTakeover` is set | `deflate.xl: withoutAKeptWindowEveryMessageStandsAlone` proves the setting; the leak itself is the caller's to judge |

## Handshake

| Attack or advisory | Applies | Defence | Test |
|---|---|---|---|
| Cross-site WebSocket hijacking (RFC 6455 section 10.2) | server | By default an `Origin` must match `Host`; a hook can replace the rule | `handshake.xl: aPageOfAnotherSiteIsRefused`, `theCallerMayDecideAboutTheOrigin` |
| Upgrade without `Connection` or `Upgrade` (CVE-2026-59898, Netty) | yes | Both are required | `handshake.xl: aRequestThatIsNoHandshakeIsRefused`, `theClientTakesOnlyTheRightAnswer` |
| Header injection through subprotocol or origin | client | Subprotocols must be tokens, an origin has no control bytes | `handshake.xl: noValueOfTheCallerCanAddAField`; `http.xl: aClientValueWithALineBreakSendsNothing` |
| Slow or quadratic header parsing (CVE-2021-32640, ws; CVE-2020-7662, websocket-extensions) | yes | One pass over each field, no regular expressions; the extensions field is capped at 4096 bytes | `extensions.xl: aFieldThatIsNoListIsRefused` proves the refusals, not the running time |
| Delimiter-only headers causing large allocations (GHSA-33vc-2298-wqj8, coder/websocket) | yes | Lists are walked in place, not split | `text.xl: membersOfAListAreFoundWithoutCase` proves the walk, not the allocations |
| Long or numerous headers (CVE-2023-43669, tungstenite; CVE-2024-37890, ws) | HTTP parser | xl-http parses and limits headers | none here |
| Old hixie drafts (CVE-2026-140003, CVE-2026-54466, websocket-driver) | no | Only version 13 is spoken | `handshake.xl: onlyVersionThirteenOnceIsTaken` |

## Left to the caller

- Timeouts and heartbeats: xl-ws has no timer. Set them on the stream and count `framesReceived()`.
- A limit on the number of connections, and on the rate of messages or pings.
- TLS (`wss`): xl-ws runs over the stream it is given.
- Authentication: `Origin` stops browsers of other sites, not other programs.
