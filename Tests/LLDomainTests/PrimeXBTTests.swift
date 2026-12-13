//
//  PrimeXBTTests.swift
//  LLDomainTests
//
//  Tests for the PrimeXBT exchange integration.
//

import Testing
import Foundation
@testable import LLDomain
import LLCore

extension RegistryHelper {
    func getBybitRegistry(signer: RequestSigner) -> ExchangeRegistry {
        getRegistry(for: [.bybit: signer, .primexbt: signer])
    }
}

final class CapturingSigner: RequestSigner, @unchecked Sendable {
    private let lock = NSLock()
    private var storedPayload: String?

    var payload: String? {
        lock.lock()
        defer { lock.unlock() }
        return storedPayload
    }

    func sign(payload: String, secret: String) throws -> String {
        lock.lock()
        storedPayload = payload
        lock.unlock()
        return "test-signature"
    }
}

@Suite("PrimeXBT")
struct PrimeXBTTests {

    // MARK: - Capabilities

    @Suite("Capabilities")
    struct CapabilitiesTests {

        @Test("Registers the three currency wallets and no key-info route")
        func testCapabilities() throws {
            let registry = RegistryHelper().getBybitRegistry(signer: CapturingSigner())
            let capabilities = try #require(registry.capabilities(for: .primexbt))

            #expect(capabilities.urls == [.production: "https://api.primexbt.com"])
            #expect(capabilities.endpoints[.wallet(.usdt)] == "/v3/trading/metrics?currency=USDT")
            #expect(capabilities.endpoints[.wallet(.usdc)] == "/v3/trading/metrics?currency=USDC")
            #expect(capabilities.endpoints[.wallet(.usd)] == "/v3/trading/metrics?currency=USD")
            #expect(capabilities.endpoints[.apiKeyInfo] == nil)
            #expect(capabilities.availableWalletTypes == [.usdt, .usdc, .usd])
            #expect(capabilities.availableEnvironments == [.production])
        }

        @Test("Exposes the exchange identifier")
        func testIdentifier() {
            #expect(ExchangeIdentifier.primexbt.rawValue == "primexbt")
        }

        @Test("Factory selects the PrimeXBT parser")
        func testParserFactory() {
            let parser = WalletDataParserFactory.parser(for: Exchange(.primexbt, wallet: .usdt))
            #expect(parser is PrimeXBTWalletDataParser)
        }
    }

    // MARK: - Parser

    @Suite("Metrics parser")
    struct ParserTests {

        @Test("Parses equity, balance and maintenance margin")
        func testParsesMetrics() throws {
            let parser = PrimeXBTWalletDataParser()
            let data = try #require(TestFixtures.PrimeXBT.successMetrics.data(using: .utf8))

            let wallet = try #require(parser.parseWalletBalance(from: data))

            #expect(wallet.totalEquity == 10057.60)
            #expect(wallet.walletBalance == 10000.00)
            #expect(wallet.maintenanceMargin == 125.50)
        }

        @Test("Parses a BTC-denominated account")
        func testParsesBTCAccount() throws {
            let parser = PrimeXBTWalletDataParser()
            let data = try #require(TestFixtures.PrimeXBT.successBTCAccount.data(using: .utf8))

            let wallet = try #require(parser.parseWalletBalance(from: data))

            #expect(wallet.totalEquity == 0.26)
            #expect(wallet.walletBalance == 0.25)
            #expect(wallet.maintenanceMargin == 0)
        }

        @Test("Returns nil for invalid JSON")
        func testInvalidJSON() throws {
            let parser = PrimeXBTWalletDataParser()
            let data = try #require(TestFixtures.EdgeCases.invalidJSON.data(using: .utf8))

            #expect(parser.parseWalletBalance(from: data) == nil)
        }

        @Test("Returns nil when required amounts are missing")
        func testMissingAmounts() throws {
            let parser = PrimeXBTWalletDataParser()
            let data = try #require(TestFixtures.EdgeCases.emptyObject.data(using: .utf8))

            #expect(parser.parseWalletBalance(from: data) == nil)
        }
    }

    // MARK: - Request builder

    @Suite("Request builder")
    struct RequestBuilderTests {

        @Test("Builds a signed GET metrics request")
        func testBuildsRequest() throws {
            let exchange = Exchange(.primexbt, wallet: .usdc)
            let registry = RegistryHelper().getBybitRegistry(signer: CapturingSigner())
            let configuration = try #require(registry.configuration(for: exchange))
            let credentials = TestFixtures.TestCredentials.primexbt
            let signer = CapturingSigner()

            let builder = PrimeXBTWalletAPIRequestBuilder(
                exchangeConfiguration: configuration,
                walletType: .usdc,
                creds: credentials,
                signer: signer
            )
            let request = try builder.createRequest()

            #expect(request.httpMethod == "GET")
            #expect(request.url?.absoluteString == "https://api.primexbt.com/v3/trading/metrics?currency=USDC")
            #expect(request.value(forHTTPHeaderField: "X-API-KEY") == credentials.apiKey)
            #expect(request.value(forHTTPHeaderField: "X-API-TIMESTAMP") != nil)
            #expect(request.value(forHTTPHeaderField: "X-API-SIGNATURE") == "test-signature")

            let payload = try #require(signer.payload)
            let lines = payload.components(separatedBy: "\n")
            #expect(lines.count == 5)
            #expect(lines[0] == "GET")
            #expect(lines[1] == "/v3/trading/metrics")
            #expect(lines[2] == "currency=USDC")
            #expect(Int(lines[3]) != nil)
            #expect(lines[4] == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        }

        @Test("Routes each wallet to its own currency endpoint")
        func testWalletRouting() throws {
            let registry = RegistryHelper().getBybitRegistry(signer: CapturingSigner())
            let wallets: [(WalletType, String)] = [(.usdt, "USDT"), (.usdc, "USDC"), (.usd, "USD")]

            for (wallet, currency) in wallets {
                let configuration = try #require(
                    registry.configuration(for: Exchange(.primexbt, wallet: wallet))
                )
                let signer = CapturingSigner()
                let builder = PrimeXBTWalletAPIRequestBuilder(
                    exchangeConfiguration: configuration,
                    walletType: wallet,
                    creds: TestFixtures.TestCredentials.primexbt,
                    signer: signer
                )
                let request = try builder.createRequest()

                #expect(request.url?.absoluteString == "https://api.primexbt.com/v3/trading/metrics?currency=\(currency)")
                let lines = try #require(signer.payload).components(separatedBy: "\n")
                #expect(lines[2] == "currency=\(currency)")
            }
        }
    }

    // MARK: - Errors

    @Suite("Error mapping")
    struct ErrorMappingTests {

        private func response(status: Int) -> HTTPURLResponse {
            HTTPURLResponse(
                url: URL(string: "https://api.primexbt.com/v3/trading/metrics")!,
                statusCode: status,
                httpVersion: nil,
                headerFields: nil
            )!
        }

        @Test("ACCESS_DENIED maps to one credentials bucket with the request id")
        func testAccessDenied() throws {
            let error = APIErrorMapper.mapHTTPResponse(
                exchange: .primexbt,
                endpoint: "/v3/trading/metrics",
                data: Data(TestFixtures.PrimeXBT.errorAccessDenied.utf8),
                response: response(status: 401)
            )

            guard case .invalidCredentials(let context) = error else {
                Issue.record("Expected invalidCredentials")
                return
            }
            #expect(context.apiCode == "ACCESS_DENIED")
            #expect(context.rawMessage == "Invalid API key or signature")
            #expect(context.requestId == "front/b6420f96-8029-4e4a-a410-8b5ca1228fd7")
        }

        @Test("NOT_PERMITTED maps to permissionDenied")
        func testNotPermitted() {
            let error = APIErrorMapper.mapHTTPResponse(
                exchange: .primexbt,
                endpoint: "/v3/trading/metrics",
                data: Data(TestFixtures.PrimeXBT.errorNotPermitted.utf8),
                response: response(status: 403)
            )

            guard case .permissionDenied(let context) = error else {
                Issue.record("Expected permissionDenied")
                return
            }
            #expect(context.apiCode == "NOT_PERMITTED")
        }

        @Test("SERVICE_UNAVAILABLE maps to a retryable server error")
        func testServiceUnavailable() {
            let error = APIErrorMapper.mapHTTPResponse(
                exchange: .primexbt,
                endpoint: "/v3/trading/metrics",
                data: Data(TestFixtures.PrimeXBT.errorServiceUnavailable.utf8),
                response: response(status: 503)
            )

            guard case .server(let context) = error else {
                Issue.record("Expected server error")
                return
            }
            #expect(context.apiCode == "SERVICE_UNAVAILABLE")
            #expect(context.httpStatus == 503)
        }

        @Test("Body detector maps ACCESS_DENIED")
        func testBodyDetectorMapsAccessDenied() throws {
            do {
                try PrimeXBTErrorDetector().detectError(
                    data: Data(TestFixtures.PrimeXBT.errorAccessDenied.utf8),
                    response: response(status: 200)
                )
                Issue.record("Expected invalidCredentials")
            } catch let error as APIDomainError {
                guard case .invalidCredentials(let context) = error else {
                    Issue.record("Expected invalidCredentials")
                    return
                }
                #expect(context.apiCode == "ACCESS_DENIED")
                #expect(context.requestId == "front/b6420f96-8029-4e4a-a410-8b5ca1228fd7")
            }
        }
    }
}
