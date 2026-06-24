import XCTest
@testable import TailscaleControl

final class ServeParserTests: XCTestCase {
    func testParsesHTTPSEntry() throws {
        let status = TailscaleServeParser.parse("https 443 -> http://127.0.0.1:3000")
        XCTAssertEqual(status.entries.count, 1)
        XCTAssertEqual(status.entries[0].reportedProtocol.rawValue.lowercased(), "https")
        XCTAssertEqual(status.entries[0].tailscalePort?.value, 443)
        XCTAssertEqual(status.entries[0].localServicePort?.value, 3000)
        XCTAssertEqual(status.entries[0].displayState, .running)
    }

    func testParsesTCPEntry() {
        let status = TailscaleServeParser.parse("tcp 9000 -> tcp://127.0.0.1:3000")
        XCTAssertEqual(status.entries.first?.reportedProtocol.rawValue.lowercased(), "tcp")
        XCTAssertEqual(status.entries.first?.commandProtocol, .tcp)
    }

    func testParsesMultipleEntries() {
        let output = """
        https 443 -> http://127.0.0.1:3000
        tcp 9000 -> tcp://127.0.0.1:3001
        """
        let status = TailscaleServeParser.parse(output)
        XCTAssertEqual(status.entries.count, 2)
    }

    func testDecodesJSONServeStatusOutput() throws {
        let output = """
        {
          "TCP": {
            "18719": { "HTTPS": true },
            "443": { "HTTPS": true },
            "9119": { "HTTPS": true }
          },
          "Web": {
            "mac-studio.tail4d2ab4.ts.net:18719": {
              "Handlers": {
                "/": { "Proxy": "http://127.0.0.1:18719" }
              }
            },
            "mac-studio.tail4d2ab4.ts.net:443": {
              "Handlers": {
                "/": { "Proxy": "http://127.0.0.1:18789" }
              }
            },
            "mac-studio.tail4d2ab4.ts.net:9119": {
              "Handlers": {
                "/": { "Proxy": "http://127.0.0.1:9120" }
              }
            }
          }
        }
        """

        let status = TailscaleServeParser.parse(output)

        XCTAssertEqual(status.entries.count, 3)
        XCTAssertEqual(status.entries.map { $0.reportedProtocol.rawValue.lowercased() }, ["https", "https", "https"])
        XCTAssertEqual(status.entries.map { $0.tailscalePort?.value }, [443, 9119, 18719])
        XCTAssertEqual(status.entries.map { $0.localServicePort?.value }, [18789, 9120, 18719])
        XCTAssertEqual(status.entries.map(\.displayState), [.running, .running, .running])
    }

    func testJSONStatusIncludesTCPForwardEntries() throws {
        let output = """
        {
          "TCP": {
            "443": { "HTTPS": true },
            "9312": { "TCPForward": "localhost:9312" }
          },
          "Web": {
            "mac-studio.tail4d2ab4.ts.net:443": {
              "Handlers": {
                "/": { "Proxy": "http://127.0.0.1:18789" }
              }
            }
          }
        }
        """

        let status = TailscaleServeParser.parse(output)

        XCTAssertEqual(status.entries.count, 2)
        let tcpEntry = try XCTUnwrap(status.entries.first { $0.commandProtocol == .tcp })
        XCTAssertEqual(tcpEntry.reportedProtocol.rawValue.lowercased(), "tcp")
        XCTAssertEqual(tcpEntry.tailscalePort?.value, 9312)
        XCTAssertEqual(tcpEntry.localServicePort?.value, 9312)
        XCTAssertEqual(tcpEntry.displayState, .running)
    }

    func testJSONStatusIncludesEveryWebHandler() throws {
        let output = """
        {
          "TCP": {
            "443": { "HTTPS": true }
          },
          "Web": {
            "mac-studio.tail4d2ab4.ts.net:443": {
              "Handlers": {
                "/": { "Proxy": "http://127.0.0.1:18789" },
                "/api": { "Proxy": "http://127.0.0.1:8642" }
              }
            }
          }
        }
        """

        let status = TailscaleServeParser.parse(output)

        XCTAssertEqual(status.entries.count, 2)
        XCTAssertEqual(status.entries.map { $0.localServicePort?.value }, [18789, 8642])
        XCTAssertEqual(Set(status.entries.map(\.id)).count, 2)
    }

    func testJSONStatusIncludesServiceScopedServeConfig() throws {
        let output = """
        {
          "TCP": {
            "443": { "HTTPS": true }
          },
          "Web": {
            "mac-studio.tail4d2ab4.ts.net:443": {
              "Handlers": {
                "/": { "Proxy": "http://127.0.0.1:18789" }
              }
            }
          },
          "Services": {
            "svc:db": {
              "TCP": {
                "5432": { "TCPForward": "127.0.0.1:5432" }
              }
            },
            "svc:web": {
              "TCP": {
                "443": { "HTTPS": true }
              },
              "Web": {
                "web.tail4d2ab4.ts.net:443": {
                  "Handlers": {
                    "/api": { "Proxy": "http://127.0.0.1:9000" }
                  }
                }
              }
            }
          }
        }
        """

        let status = TailscaleServeParser.parse(output)

        XCTAssertEqual(status.entries.count, 3)
        XCTAssertEqual(status.entries.map { $0.localServicePort?.value }, [18789, 9000, 5432])
        XCTAssertTrue(status.entries.contains { $0.sourceLine.contains("svc:db") })
        XCTAssertTrue(status.entries.contains { $0.sourceLine.contains("svc:web") })
    }

    func testJSONStatusIgnoresWebEntriesWithoutProxyHandlers() {
        let output = """
        {
          "TCP": { "9116": { "HTTPS": true } },
          "Web": {
            "mac-studio.tail4d2ab4.ts.net:9116": { "Handlers": {} }
          }
        }
        """

        let status = TailscaleServeParser.parse(output)

        XCTAssertTrue(status.entries.isEmpty)
    }

    func testEmptyStatusProducesEmptyEntries() {
        let status = TailscaleServeParser.parse("")
        XCTAssertTrue(status.entries.isEmpty)
        XCTAssertNotNil(status.lastSuccessfulRefresh)
    }

    func testMalformedRowsDoNotCrash() {
        let status = TailscaleServeParser.parse("https missing-port")
        XCTAssertEqual(status.entries.first?.displayState, .malformed)
        XCTAssertNotNil(status.entries.first?.validationIssue)
    }

    func testUnsupportedProtocolIsPreservedForDisplay() {
        let status = TailscaleServeParser.parse("websocket 8443 -> http://127.0.0.1:3000")
        XCTAssertEqual(status.entries.first?.reportedProtocol.rawValue.lowercased(), "websocket")
        XCTAssertNil(status.entries.first?.commandProtocol)
        XCTAssertEqual(status.entries.first?.displayState, .unsupported)
    }

    func testOffStateDerivesStartOnlyAvailability() throws {
        let status = TailscaleServeParser.parse("https 443 -> http://127.0.0.1:3000 off")
        let entry = try XCTUnwrap(status.entries.first)
        XCTAssertTrue(entry.canStart)
        XCTAssertFalse(entry.canStop)
    }
}

