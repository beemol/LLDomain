//
//  LogType.swift
//  bbticker
//
//  Created by Aleh Fiodarau on 12/3/26.
//

public enum LogType: String {
    case error, info, debug
}

public enum LogCategory: String {
    case api, keychain, iap, background, siri, other
}

public protocol LogsProtocol {
    func log(type: LogType, message: String, category: LogCategory)
}
