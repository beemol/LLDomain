import Foundation

// MARK: - Errors

///  error body for every failed request
public struct VaultErrorResponse: Codable, Sendable, Equatable {
    public let code: VaultAPIErrorCode
    public let message: String?
    /// Present only for `.conflict`: the version the server currently holds.
    public let currentRecordVersion: Int64?

    public init(code: VaultAPIErrorCode, message: String? = nil, currentRecordVersion: Int64? = nil) {
        self.code = code
        self.message = message
        self.currentRecordVersion = currentRecordVersion
    }
}

/// A typed local error thrown by validate()
public enum VaultWireValidationError: Error, Equatable {
    case invalidAuthKey
    case invalidRecordID
    case invalidNonce
    case invalidSealedPayload
    case unsupportedSchemaVersion(Int)
}

// MARK: - Record envelope (ciphertext only)

/// What the server stores. It contains no plaintext and no key material.
/// Everything meaningful is inside sealed
public struct VaultRecordEnvelope: Codable, Sendable, Equatable {
    public let recordId: String        // opaque, HMAC-derived, base64url
    public let keyVersion: Int         // master-key generation
    public let recordVersion: Int64    // per-record monotonic version
    public let nonce: String           // base64url(12 bytes)
    public let sealed: String          // base64url(ciphertext || GCM tag)
    public let deleted: Bool           // tombstone flag; payload still sealed

    public init(
        recordId: String,
        keyVersion: Int,
        recordVersion: Int64,
        nonce: String,
        sealed: String,
        deleted: Bool
    ) {
        self.recordId = recordId
        self.keyVersion = keyVersion
        self.recordVersion = recordVersion
        self.nonce = nonce
        self.sealed = sealed
        self.deleted = deleted
    }
}

public extension VaultRecordEnvelope {
    /// Server-side and client-side guard. Call before persisting or sending.
    func validate() throws {
        guard Self.isValidRecordID(recordId) else {
            throw VaultWireValidationError.invalidRecordID
        }
        guard keyVersion >= 1, recordVersion >= 1 else {
            throw VaultWireValidationError.invalidRecordID
        }
        guard let nonceData = Base64URL.decode(nonce),
              nonceData.count == VaultAPIContract.nonceByteCount else {
            throw VaultWireValidationError.invalidNonce
        }
        guard let sealedData = Base64URL.decode(sealed),
              sealedData.count >= VaultAPIContract.minSealedByteCount,
              sealedData.count <= VaultAPIContract.maxSealedByteCount else {
            throw VaultWireValidationError.invalidSealedPayload
        }
    }

    static func isValidRecordID(_ value: String) -> Bool {
        guard (16...VaultAPIContract.maxRecordIDLength).contains(value.count) else {
            return false
        }
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")
        return value.unicodeScalars.allSatisfy { allowed.contains($0) }
    }
}

// MARK: - Requests / responses

public struct CreateVaultRequest: Codable, Sendable {
    public let id: UUID
    public let authKey: String      // base64url(32 random bytes); server stores only SHA-256(authKey)
    public let schemaVersion: Int

    public init(id: UUID, authKey: String, schemaVersion: Int = VaultAPIContract.schemaVersion) {
        self.id = id
        self.authKey = authKey
        self.schemaVersion = schemaVersion
    }

    public func validate() throws {
        guard let keyData = Base64URL.decode(authKey), keyData.count == 32 else {
            throw VaultWireValidationError.invalidAuthKey
        }
        guard schemaVersion == VaultAPIContract.schemaVersion else {
            throw VaultWireValidationError.unsupportedSchemaVersion(schemaVersion)
        }
    }
}

/// “create or update this record, here is the envelope.”
public struct UpsertVaultRecordRequest: Codable, Sendable {
    public let envelope: VaultRecordEnvelope

    public init(envelope: VaultRecordEnvelope) {
        self.envelope = envelope
    }
}

/// confirm what the server accepted
public struct UpsertVaultRecordResponse: Codable, Sendable {
    public let recordVersion: Int64
    /// Monotonic vault-wide cursor assigned when the write was accepted.
    public let revision: Int64

    public init(recordVersion: Int64, revision: Int64) {
        self.recordVersion = recordVersion
        self.revision = revision
    }
}

/// “give me everything that changed since X.”
public struct VaultPullResponse: Codable, Sendable {
    public let records: [VaultRecordEnvelope]
    /// Pass back as `?since=` on the next pull.
    public let cursor: Int64
    public let headVersion: Int64

    public init(records: [VaultRecordEnvelope], cursor: Int64, headVersion: Int64) {
        self.records = records
        self.cursor = cursor
        self.headVersion = headVersion
    }
}

/// cheap health/consistency check without transferring records.
public struct VaultMetaResponse: Codable, Sendable {
    public let headVersion: Int64
    public let schemaVersion: Int

    public init(headVersion: Int64, schemaVersion: Int) {
        self.headVersion = headVersion
        self.schemaVersion = schemaVersion
    }
}
