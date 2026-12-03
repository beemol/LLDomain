//
//  ApiKeyInfo.swift
//  bbticker
//
//  Created by Aleh Fiodarau on 12/3/26.
//

import Foundation

public protocol ApiKeyInfo: Sendable {
    var expiredAt: Date? { get }
    var deadlineDay: Int? { get }
    var createdAt: Date { get }
}

extension ApiKeyInfoData: ApiKeyInfo { }
