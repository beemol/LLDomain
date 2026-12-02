//
//  TestFixtures.swift
//  LLCoreTests
//
//  JSON response fixtures for testing
//

import Foundation
@testable import LLCore

public enum TestFixtures {
    
    // MARK: - Bybit Fixtures
    
    public enum Bybit {
        public static let successUnified = """
        {
            "retCode": 0,
            "retMsg": "OK",
            "result": {
                "totalEquity": "1000.00",
                "totalWalletBalance": "900.00",
                "totalMaintenanceMargin": "50.00"
            },
            "retExtInfo": {},
            "time": 1759564016973
        }
        """
        
        public static let successSpot = """
        {
            "retCode": 0,
            "retMsg": "OK",
            "result": {
                "list": [
                    {
                        "accountType": "SPOT",
                        "coin": [
                            {"coin": "BTC", "walletBalance": "0.0000"},
                            {"coin": "USDT", "walletBalance": "123.45"}
                        ]
                    }
                ]
            },
            "retExtInfo": {},
            "time": 1759564016973
        }
        """
        
        public static let errorAPIKeyExpired = """
        {
            "retCode": 33004,
            "retMsg": "Your api key has expired.",
            "result": {},
            "retExtInfo": {},
            "time": 1759564016973
        }
        """
        
        public static let errorInvalidSignature = """
        {
            "retCode": 10004,
            "retMsg": "Invalid signature",
            "result": {},
            "retExtInfo": {},
            "time": 1759564016973
        }
        """
        
        public static let errorIPNotAllowed = """
        {
            "retCode": 10006,
            "retMsg": "IP address not in whitelist",
            "result": {},
            "retExtInfo": {},
            "time": 1759564016973
        }
        """
        
        public static let errorRateLimited = """
        {
            "retCode": 10016,
            "retMsg": "Too many requests",
            "result": {},
            "retExtInfo": {},
            "time": 1759564016973
        }
        """
        
        public static let errorPermissionDenied = """
        {
            "retCode": 10018,
            "retMsg": "Permission denied for this API",
            "result": {},
            "retExtInfo": {},
            "time": 1759564016973
        }
        """
        
        public static let errorUnknown = """
        {
            "retCode": 99999,
            "retMsg": "Unknown error occurred",
            "result": {},
            "retExtInfo": {},
            "time": 1759564016973
        }
        """
    }
    
    // MARK: - KuCoin Fixtures
    
    public enum KuCoin {
        public static let successFutures = """
        {
            "code": "200000",
            "data": {
                "accountEquity": 1000.50,
                "availableBalance": 950.25,
                "marginBalance": 75.50,
                "currency": "USDT"
            }
        }
        """
        
        public static let successSpot = """
        {
            "code": "200000",
            "data": [
                {
                    "id": "123456",
                    "currency": "USDT",
                    "type": "main",
                    "balance": "1000.00",
                    "available": "950.00",
                    "holds": "50.00"
                },
                {
                    "id": "123457",
                    "currency": "BTC",
                    "type": "trade",
                    "balance": "0.5",
                    "available": "0.5",
                    "holds": "0.0"
                }
            ]
        }
        """
        
        public static let errorAPIKeyNotExists = """
        {
            "code": "400003",
            "msg": "KC-API-KEY not exists"
        }
        """
        
        public static let errorInvalidSignature = """
        {
            "code": "400005",
            "msg": "KC-API-SIGN Invalid"
        }
        """
        
        public static let errorPermissionDenied = """
        {
            "code": "400006",
            "msg": "Permission denied"
        }
        """
        
        public static let errorRateLimited = """
        {
            "code": "429000",
            "msg": "Too Many Requests"
        }
        """
    }
    
    // MARK: - Binance Fixtures
    
    public enum Binance {
        public static let successFutures = """
        {
            "totalMarginBalance": "1234.56789",
            "totalWalletBalance": "1200.00000",
            "totalMaintMargin": "100.00000",
            "availableBalance": "1100.00000"
        }
        """
        
        public static let errorInvalidAPIKey = """
        {
            "code": -2014,
            "msg": "API-key format invalid."
        }
        """
        
        public static let errorInvalidSignature = """
        {
            "code": -1022,
            "msg": "Signature for this request is not valid."
        }
        """
        
        public static let errorTimestamp = """
        {
            "code": -1021,
            "msg": "Timestamp for this request is outside of the recvWindow."
        }
        """
        
        public static let errorRateLimited = """
        {
            "code": -1003,
            "msg": "Too much request weight used"
        }
        """
    }
    
    // MARK: - PrimeXBT Fixtures

    public enum PrimeXBT {
        public static let successMetrics = """
        {
            "accountId": "L123456",
            "name": "L123456",
            "currency": "USD",
            "currencyScale": 2,
            "realMoney": false,
            "type": "DEMO",
            "server": "DEMO",
            "balance": 10000.00,
            "bonus": 50.00,
            "equity": 10057.60,
            "upl": 7.60,
            "maintenanceMargin": 125.50,
            "marginRatio": 1.25
        }
        """

        public static let successBTCAccount = """
        {
            "accountId": "L654321",
            "currency": "BTC",
            "currencyScale": 8,
            "balance": 0.25000000,
            "equity": 0.26000000,
            "maintenanceMargin": 0.0
        }
        """

        public static let errorAccessDenied = """
        {
            "code": "ACCESS_DENIED",
            "description": "Invalid API key or signature",
            "rid": "front/b6420f96-8029-4e4a-a410-8b5ca1228fd7"
        }
        """

        public static let errorNotPermitted = """
        {
            "code": "NOT_PERMITTED",
            "description": "The key permission is read and the route needs trade",
            "rid": "front/1c3a9a52-0f2f-4d34-b0e9-1c3a3c3d2f1a"
        }
        """

        public static let errorServiceUnavailable = """
        {
            "code": "SERVICE_UNAVAILABLE",
            "description": "The server is still loading keys, retry shortly",
            "rid": "front/9d2b7f11-2c64-4f0e-9c8e-5a1f0e2b3c4d"
        }
        """
    }

    // MARK: - Invalid/Edge Cases
    
    public enum EdgeCases {
        public static let invalidJSON = "{ invalid json"
        public static let emptyResponse = ""
        public static let emptyObject = "{}"
        public static let emptyArray = "[]"
    }
    
    // MARK: - Test Credentials
    
    public enum TestCredentials {
        public static let bybit = Credentials(
            apiKey: "test-bybit-key",
            apiSecret: "test-bybit-secret",
            passphrase: nil
        )
        
        public static let kucoin = Credentials(
            apiKey: "test-kucoin-key",
            apiSecret: "test-kucoin-secret",
            passphrase: "test-passphrase"
        )
        
        public static let binance = Credentials(
            apiKey: "test-binance-key",
            apiSecret: "test-binance-secret",
            passphrase: nil
        )

        /// Placeholder only. PrimeXBT secrets are base64 PKCS#8 Ed25519 keys;
        /// tests that need a real signature generate one with CryptoKit.
        public static let primexbt = Credentials(
            apiKey: "test-primexbt-key",
            apiSecret: "MC4CAQAwBQYDK2VwBCIEIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
            passphrase: nil
        )
    }
}

