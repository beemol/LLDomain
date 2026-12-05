import Foundation

/// Single source of truth for limits shared by the app and the Vapor backend.
public enum VaultAPIContract {
    /// Bump only when the wire format changes in a breaking way.
    public static let schemaVersion = 1

    public static let nonceByteCount = 12                    // AES-GCM nonce
    public static let minSealedByteCount = 16                // GCM tag
    public static let maxSealedByteCount = 8 * 1024          // envelope payload cap
    public static let maxRecordIDLength = 128
    public static let maxBodyBytes = 16 * 1024               // must match server limit

    public static let pathPrefix = "v1"
}

/// Stable error codes. Raw values are part of the wire contract — never rename them.
public enum VaultAPIErrorCode: String, Codable, Sendable {
    case unauthorized
    case notFound
    case conflict
    case invalidRequest
    case payloadTooLarge
    case unsupportedSchema
    case internalError = "internal"
}
