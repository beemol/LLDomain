//
//  ExchangeIdentifierDomain.swift
//  bbticker
//
//  Created by Aleh Fiodarau on 10/9/26.
//

import LLCore

public extension ExchangeIdentifier {
    
    // Known exchanges - compiler-checked
    static let bybit = ExchangeIdentifier(rawValue: "bybit")
    static let kucoin = ExchangeIdentifier(rawValue: "kucoin")
    static let binance = ExchangeIdentifier(rawValue: "binance")

    // PrimeXBT issues one API key per trading account, and an account is
    // denominated in a single currency. Each currency account is therefore its
    // own exchange: its own key, wallet and history.
    static let primexbtUSDT = ExchangeIdentifier(rawValue: "primexbt-usdt")
    static let primexbtUSDC = ExchangeIdentifier(rawValue: "primexbt-usdc")
    static let primexbtUSD = ExchangeIdentifier(rawValue: "primexbt-usd")
}

public extension ExchangeIdentifier {
    /// Human-readable name for pickers and messages.
    var displayName: String {
        switch self {
        case .bybit: return "Bybit"
        case .kucoin: return "KuCoin"
        case .binance: return "Binance"
        case .primexbtUSDT: return "PrimeXBT USDT"
        case .primexbtUSDC: return "PrimeXBT USDC"
        case .primexbtUSD: return "PrimeXBT USD"
        default: return rawValue.capitalized
        }
    }
}
