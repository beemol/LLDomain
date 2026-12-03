//
//  LLAPIServiceWrapper.swift
//  bbticker
//
//  Wrapper around LLApiService that provides analytics tracking and error handling.
//  This replaces BBAPIService with a cleaner, flatter error handling approach.
//

import Foundation
import LLApiService
import LLCore

public extension Exchange {
    /// Stable identifier for the exchange + environment pair, used as a credential account key.
    /// Format: "bybit:production", "kucoin:testnet", etc.
    var envIDString: String {
        "\(identifier.rawValue):\(environment.rawValue)"
    }
}

@MainActor
public final class LLAPIServiceWrapper: APIServiceProtocol {
    
    public init(registry: ExchangeRegistryProtocol,
       credentialManager: CredentialManagerProtocol,
              urlSession: URLSessionProtocol,
                exchange: Exchange,
                  logger: LogsProtocol? = nil,
               analytics: (any AnalyticsManagerProtocol)? = nil) {
        
        self.credentialManager = credentialManager
        self.exchange = exchange
        self.urlSession = urlSession
        self.registry = registry
        self.logger = logger
        self.analytics = analytics
    }
    
    public let registry: ExchangeRegistryProtocol
    
    private let credentialManager: CredentialManagerProtocol
    private let exchange: Exchange
    private let urlSession: URLSessionProtocol
    private let logger: LogsProtocol?
    private let analytics: (any AnalyticsManagerProtocol)?
    
    private func getService<E: Endpoint>(for exchange: Exchange,
                            endpoint: E,
                            credentials: Credentials) throws -> LLApiService<E.Output> {

        guard let configuration = registry.configuration(for: exchange) else { throw APIError.invalidRequest }
        
        return try LLApiServiceBuilder(registry: registry).make(
            for: exchange,
            exchangeConfiguration: configuration,
            endpoint: endpoint,
            credentials: credentials,
            networkService: LLNetworkService(urlSession: urlSession))
    }
    
    public func fetchApiKeyInfo(for exchange: LLCore.Exchange) async throws -> ApiKeyInfo {
        let endpointIDForAnalytics = "api-key-info"
        
        do {
            let endpoint = APIKeyInfoEndpoint()
            let account = exchange.envIDString
            let credentials = try await credentialManager.getCredentials(forAccount: account)
            
            let service = try getService(for: exchange, endpoint: endpoint, credentials: credentials)
            let apiKeyInfo = try await service.execute()
            
            // Track success, but do not block result
            if let analytics {
                Task.detached {
                    await analytics.track(.apiSuccess(endpoint: endpointIDForAnalytics))
                }
            }
            return apiKeyInfo
            
        } catch let domainError as APIDomainError {
            // Domain error from error detector (HTTP or application-level)
            logger?.log(type: .error, message: "Domain error: \(domainError.userMessage)", category: .api)
            await analytics?.track(.apiFailure(
                endpoint: endpointIDForAnalytics,
                error: "domain_\(domainError.context.apiCode ?? "unknown")"
            ))
            throw domainError
            
        } catch let apiError as APIError {
            // Simple API error (parse error, invalid request, etc.)
            logger?.log(type: .error, message: "API error: \(apiError.localizedDescription)", category: .api)
            await analytics?.track(.apiFailure(
                endpoint: endpointIDForAnalytics,
                error: "api_\(apiError.localizedDescription)"
            ))
            throw apiError
            
        } catch {
            // Network or unknown error - map to domain error
            logger?.log(type: .error, message: "Network error: \(error.localizedDescription)", category: .api)
            await analytics?.track(.apiFailure(
                endpoint: endpointIDForAnalytics,
                error: error.localizedDescription
            ))
            
            let mapped = APIErrorMapper.mapNetworkError(
                error,
                exchange: exchange.identifier,
                endpoint: endpointIDForAnalytics
            )
            throw mapped
        }
    }
    
    public func fetchWalletBalanceForCurrentExchange() async throws -> WalletData {
        return try await fetchWalletBalance(for: exchange)
    }
    
    public func fetchWalletBalance(for exchange: Exchange) async throws -> WalletData {
        let endpointIDForAnalytics = "wallet-balance"
        
        do {
            let endpoint = WalletEndpoint(exchange.walletType)
            let account = exchange.envIDString
            let credentials = try await credentialManager.getCredentials(forAccount: account)
            
            let service = try getService(for: exchange, endpoint: endpoint, credentials: credentials)
            //let service = try LLApiServiceBuilder.make(for: exchange, exchangeConfiguration: configuration, endpoint: endpoint, credentials: credentials, networkService: LLNetworkService(urlSession: urlSession))
            let walletData = try await service.execute()
            
            // Track success, but do not block result
            if let analytics {
                Task.detached {
                    await analytics.track(.apiSuccess(endpoint: endpointIDForAnalytics))
                }
            }
            return walletData
            
        } catch let domainError as APIDomainError {
            // Domain error from error detector (HTTP or application-level)
            logger?.log(type: .error, message: "Domain error: \(domainError.userMessage)", category: .api)
            await analytics?.track(.apiFailure(
                endpoint: endpointIDForAnalytics,
                error: "domain_\(domainError.context.apiCode ?? "unknown")"
            ))
            throw domainError
            
        } catch let apiError as APIError {
            // Simple API error (parse error, invalid request, etc.)
            logger?.log(type: .error, message: "API error: \(apiError.localizedDescription)", category: .api)
            await analytics?.track(.apiFailure(
                endpoint: endpointIDForAnalytics,
                error: "api_\(apiError.localizedDescription)"
            ))
            throw apiError
            
        } catch {
            // Network or unknown error - map to domain error
            logger?.log(type: .error, message: "Network error: \(error.localizedDescription)", category: .api)
            await analytics?.track(.apiFailure(
                endpoint: endpointIDForAnalytics,
                error: error.localizedDescription
            ))
            
            let mapped = APIErrorMapper.mapNetworkError(
                error,
                exchange: exchange.identifier,
                endpoint: endpointIDForAnalytics
            )
            throw mapped
        }
    }
}
