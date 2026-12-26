# Conformance

Status of each part of the RFCs, with the test under `src/` that proves it. "partial" says what is missing.

## RFC 6455

| Section | Subject | Status | Test |
|---|---|---|---|
| 1.3, 4.2.2 | Key and accept | done | `handshake.xl: theSampleOfTheRfcIsAnswered`, `keysAreNewEachTime` |
| 4.1 | Client handshake and checks | done | `handshake.xl: theClientTakesOnlyTheRightAnswer`; `http.xl: theClientOpensASocketAndKeepsWhatCameWithTheAnswer`, `theClientRefusesAWrongAccept` |
| 4.2 | Server handshake and checks | done | `handshake.xl: aRequestThatIsNoHandshakeIsRefused`, `aKeyMustBeSixteenBytesOnce`; `http.xl: theServerAnswersTheHandshakeOfTheRfc` |
| 4.4 | Version negotiation | done | `http.xl: theServerSaysWhyItRefuses` |
| 1.9, 11.3.4 | Subprotocols | done | `handshake.xl: theSubprotocolMustBeOneThatWasOffered` |
| 5.2 | Framing, opcodes, three length forms | done | `frame.xl: theExamplesOfTheRfcParse`, `aWrittenHeaderReadsBack`; `writer.xl: everyLengthIsWrittenRightForBothSides` |
| 5.1, 5.3 | Masking | done | `frame.xl: maskingByWordsEqualsMaskingByBytes`; `socket.xl: aWrongMaskingDirectionFailsTheConnection` |
| 5.4 | Fragmentation | done | `socket.xl: aFragmentedMessageSplitAtEveryByteReadsTheSame`, `aMessageIsSentInPartsWithControlFramesBetween` |
| 5.5 | Control frames | done | `frame.xl: badControlFramesAreRefused` |
| 5.5.1, 7.1 | Close handshake | done; the caller closes the TCP stream | `socket.xl: theCloseOfThePeerIsAnsweredOnce`, `ourCloseWaitsForThePeerAndSendsNothingMore` |
| 5.5.2, 5.5.3 | Ping and pong | done | `socket.xl: aPingFloodIsAnsweredWithoutAQueue`, `messagesGoBothWaysBetweenAClientAndAServer` |
| 5.6, 8.1 | Text and binary, UTF-8 | done | `socket.xl: invalidUtf8FailsTheConnectionAsSoonAsItIsSeen`; `utf8.xl: everyCutOfATextGivesTheSameAnswer` |
| 7.1.5, 7.4 | Close codes | done | `close.xl: onlyRegisteredAndPrivateCodesAreOnTheWire` |
| 7.1.7 | Failing the connection | done | `error.xl: eachProtocolFailureHasItsCloseCode`; `socket.xl: reservedBitsAndBadOrderFailTheConnection` |
| 7.2.3 | Reconnect backoff | not in scope | none |
| 9 | Extension negotiation | done for permessage-deflate | `extensions.xl: theClientChecksTheAnswerAgainstItsOffer` |
| 10.2 | Origin | done | `handshake.xl: aPageOfAnotherSiteIsRefused` |
| 10.4 | Implementation limits | done | `socket.xl: fragmentsMayNotPassTheLimitOfAMessage` |

## RFC 7692 (permessage-deflate)

| Section | Subject | Status | Test |
|---|---|---|---|
| 5, 7.1 | Negotiation and parameters | done | `extensions.xl: theServerAnswersTheParametersOfAnOffer`, `theServerPassesOverAnOfferItCannotServe`, `theClientHoldsTheServerToWhatItAsked` |
| 6 | RSV1 on the first frame only | done | `socket.xl: theCompressionBitBelongsToTheFirstFrameOnly` |
| 7.2.1 | Compression | done: sync flush, the last four bytes removed | `deflate.xl: aMessageKeptInTheWindowGetsShorter`, `whatDoesNotCompressIsSentAsItIs` |
| 7.2.2, 7.2.3 | Decompression, whole or in pieces | done | `deflate.xl: theExamplesOfTheRfcDecompress`, `piecesGiveTheSameMessage`; `socket.xl: aCompressedMessageIsStreamedWithItsOwnLimit` |
| 7.2.3.4 | A peer that ends with a final block | done | `deflate.xl: theWindowIsKeptAfterAFinalBlock` |
| 7.1.1 | Context takeover | done, both directions | `deflate.xl: aPeerThatKeepsItsWindowIsUnderstood`, `withoutAKeptWindowEveryMessageStandsAlone` |
| 7.1.2 | Window bits | done, both directions | `deflate.xl: aSmallWindowIsKeptToByBothSides`; `extensions.xl: theServerAnswersTheParametersOfAnOffer` |

## RFC 8441 and RFC 9220 (Extended CONNECT)

| Subject | Status | Test |
|---|---|---|
| Handshake rules without key and accept | done | `handshake.xl: anExtendedConnectNeedsNoKey`, `anExtendedConnectAnswerIsAnyTwoHundred` |
| Server: an Extended CONNECT request of xl-http read into the rules | done | `http.xl: anExtendedConnectIsReadAndAnswered`, `aRequestWithoutTheWebSocketProtocolIsNoWebSocket` |
| Server and client over a real HTTP/2 or HTTP/3 connection | partial: the caller wires the tunnel; xl-ws tests none (xl-web tests HTTP/2), and there is no client helper | none here |

## Autobahn test suite

Local run on macOS arm64, the suite in Docker (amd64 emulation), the echo adapters of `test/autobahn` built with `-O3`.
It is not part of CI.

| Side | Cases | Result |
|---|---|---|
| Server | 1 to 11 (301 cases) | 298 OK, 3 informational (7.1.6, 7.13.1, 7.13.2) |
| Server | 12 and 13, compression (216 cases) | 216 OK |
| Client | 1 to 11 (301 cases) | 298 OK, 3 informational (7.1.6, 7.13.1, 7.13.2) |
| Client | 12 and 13, compression (216 cases) | 216 OK |

The server runs used xl-http 0.4.0, the client runs 0.4.1, which changes HTTP/3 only.
