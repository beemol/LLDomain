//
//  AnalyticsEvent.swift
//  bbticker
//
//  Created by Aleh Fiodarau on 12/3/26.
//

import Foundation

/// A single analytics event that can be forwarded to any analytics backend.
///
/// Events are defined per module: `LLDomain` owns the domain-level families
/// (such as `APIEvent`), while app modules define their own enums conforming
/// to this protocol (e.g. widget, Siri or IAP events).
public protocol AnalyticsEventProtocol: Sendable {
    /// Stable event name sent to the analytics backend (e.g. "api_success").
    var name: String { get }

    /// Optional payload sent alongside the event.
    var parameters: [String: Any]? { get }
}

// MARK: - Core (LLDomain) events

/// Events emitted by the API layer.
public enum APIEvent: AnalyticsEventProtocol {
    case apiSuccess(endpoint: String)
    case apiFailure(endpoint: String, error: String)
    
    public var name: String {
        switch self {
        case .apiSuccess:
            return "api_success"
        case .apiFailure:
            return "api_failure"
        }
    }
    
    public var parameters: [String: Any]? {
        switch self {
        case .apiSuccess(let endpoint):
            return [
                "endpoint": endpoint
            ]
            
        case .apiFailure(let endpoint, let error):
            return [
                "endpoint": endpoint,
                "error": error
            ]
        }
    }
}

// MARK: - Analytics Manager Protocol

public protocol AnalyticsManagerProtocol: Actor {
    var isEnabled: Bool { get set }
    
    func track(_ event: any AnalyticsEventProtocol)
}

// MARK: - Typed conveniences

public extension AnalyticsManagerProtocol {
    /// Keeps `track(.apiSuccess(endpoint: ...))` ergonomics for both concrete
    /// managers and mocks typed as `any AnalyticsManagerProtocol`.
    func track(_ event: APIEvent) async {
        track(event as any AnalyticsEventProtocol)
    }
}
