//
//  ExchangeRegistryDomain.swift
//  bbticker
//
//  Created by Aleh Fiodarau on 10/9/26.
//

import Foundation
import LLCore
import LLApiService

extension ExchangeRegistry {}

public class RegistryHelper {
    public init() {}
    
    public func defaultCapabilitiesForBybit() -> ExchangeCapabilities {
        ExchangeCapabilities(
            urls: [
                .production: "https://api.bybit.com",
                .testnet: "https://api-testnet.bybit.com",
                .demo: "https://api-demo.bybit.com"
            ],
            endpoints: [
                .wallet(.unified): "/v5/account/wallet-balance?accountType=UNIFIED",
                .wallet(.spot): "/v5/account/wallet-balance?accountType=SPOT",
                .wallet(.futures): "/v5/account/wallet-balance?accountType=CONTRACT",
                .apiKeyInfo: "/v5/user/query-api"
            ]
        )
    }
    
    func defaultCapabilitiesForKucoin() -> ExchangeCapabilities {
        ExchangeCapabilities(
            urls: [
                .production: "https://api-futures.kucoin.com",
                .testnet: "https://api-sandbox-futures.kucoin.com",
                .demo: "https://api-sandbox-futures.kucoin.com"
            ],
            endpoints: [
                .wallet(.unified): "/api/v1/accounts",
                .wallet(.spot): "/api/v1/accounts?type=main",
                .wallet(.futures): "/api/v1/account-overview?currency=USDT",
                .apiKeyInfo: "/api/v1/user-info/all-sub-users"
            ]
        )
    }
    
    public func defaultCapabilitiesForPrimeXBT() -> ExchangeCapabilities {
        // A PrimeXBT margin account is denominated in a single currency, so the
        // exchange exposes one wallet per supported currency. Demo and live keys
        // share the same host; only the key determines which account is read.
        // There is no key-info route.
        ExchangeCapabilities(
            urls: [
                .production: "https://api.primexbt.com"
            ],
            endpoints: [
                .wallet(.usdt): "/v3/trading/metrics?currency=USDT",
                .wallet(.usdc): "/v3/trading/metrics?currency=USDC",
                .wallet(.usd): "/v3/trading/metrics?currency=USD"
            ]
        )
    }
    
    public func getRegistry(for exchanges: [ExchangeIdentifier: RequestSigner]) -> ExchangeRegistry {
        struct MockSigner: RequestSigner {
            func sign(payload: String, secret: String) throws -> String {
                let input = "\(secret):\(payload)"
                return input.data(using: .utf8)!.base64EncodedString()
            }
        }
        
        
        var capabilities: [ExchangeIdentifier: ExchangeCapabilities] = [:]
        var parserFactories: [ExchangeIdentifier: @Sendable (EndpointID) -> any LLResponseParserProtocol] = [:]
        var errorDetectors: [ExchangeIdentifier: LLDomainErrorDetector] = [:]
        var requestBuilderFactories: [ExchangeIdentifier: @Sendable (ExchangeConfiguration, Credentials, EndpointID) -> LLAPIRequestBuilder] = [:]
        
        for exchangeID in exchanges.keys {
            
            switch exchangeID {
            case .bybit:
                capabilities[.bybit] = defaultCapabilitiesForBybit()
                
                let bybitParserFactory: @Sendable (EndpointID) -> any LLResponseParserProtocol = { endpointType in
                    switch endpointType {
                    case .wallet(_):
                        return BybitUnifiedWalletDataParser()
                    case .apiKeyInfo:
                        return ByBitApiKeyInfoParser()
                    }
                }
                
                parserFactories[.bybit] = bybitParserFactory
                errorDetectors[.bybit] = BybitErrorDetector()
                
                let signer = exchanges[.bybit] ?? MockSigner()
                let bybitRequestBuilderFactory: @Sendable (ExchangeConfiguration, Credentials, EndpointID) -> LLAPIRequestBuilder = { config, creds, endpointType in
                    switch endpointType {
                    case .wallet(let walletType):
                        return BybitWalletAPIRequestBuilder(exchangeConfiguration: config, walletType: walletType, creds: creds, signer: signer)
                    case .apiKeyInfo:
                        return BybitAPIKeyInfoAPIRequestBuilder(exchangeConfiguration: config, creds: creds, signer: signer)
                    }
                }
                
                requestBuilderFactories[.bybit] = bybitRequestBuilderFactory
                
            default: // PrimeXBT
                capabilities[.primexbt] = defaultCapabilitiesForPrimeXBT()
                
                let primeXBTParserFactory: @Sendable (EndpointID) -> any LLResponseParserProtocol = { endpointType in
                    switch endpointType {
                    case .wallet(_):
                        return PrimeXBTWalletDataParser()
                    case .apiKeyInfo:
                        // PrimeXBT has no key-info route; the expiration check is a no-op.
                        return PrimeXBTWalletDataParser()
                    }
                }
                
                parserFactories[.primexbt] = primeXBTParserFactory
                errorDetectors[.primexbt] = PrimeXBTErrorDetector()
                
                let signer = exchanges[.primexbt] ?? MockSigner()
                let primeXBTRequestBuilderFactory: @Sendable (ExchangeConfiguration, Credentials, EndpointID) -> LLAPIRequestBuilder = { config, creds, endpointType in
                    switch endpointType {
                    case .wallet(let walletType):
                        return PrimeXBTWalletAPIRequestBuilder(exchangeConfiguration: config, walletType: walletType, creds: creds, signer: signer)
                    case .apiKeyInfo:
                        // Not registered in capabilities. Fail explicitly if ever called.
                        return UnsupportedAPIRequestBuilder()
                    }
                }
                
                requestBuilderFactories[.primexbt] = primeXBTRequestBuilderFactory
            }
        }
        
        return ExchangeRegistry(capabilities: capabilities,
                             parserFactories: parserFactories,
                              errorDetectors: errorDetectors,
                     requestBuilderFactories: requestBuilderFactories)
    }
}

private struct UnsupportedAPIRequestBuilder: LLAPIRequestBuilder {
    func createRequest() throws -> URLRequest {
        throw APIError.invalidRequest
    }
}
