import Foundation

// MARK: - KDF

/// Which key-derivation function protects the recovery bundle.
/// Raw values are part of the wire contract — never rename them.
public enum VaultKDFAlgorithm: String, Codable, Sendable {
    case pbkdf2SHA256 = "pbkdf2-sha256"
    case argon2id = "argon2id"
}

/// Everything the client needs to re-derive the key-encryption key from the password.
/// Stored next to the ciphertext; any tampering is detected because these parameters
/// are bound into the AES-GCM additional authenticated data.
public struct VaultKDFParameters: Codable, Sendable, Equatable {
    public static let defaultPBKDF2Iterations = 600_000
    public static let minimumPBKDF2Iterations = 100_000

    public static let minimumArgon2MemoryKiB = 19 * 1024
    public static let minimumArgon2Iterations = 2
    public static let minimumArgon2Parallelism = 1

    public let algorithm: VaultKDFAlgorithm
    /// base64url-encoded salt (16+ bytes).
    public let salt: String
    /// PBKDF2 and Argon2id both use this.
    public let iterations: Int?
    /// Argon2id only.
    public let memoryKiB: Int?
    /// Argon2id only.
    public let parallelism: Int?

    public init(
        algorithm: VaultKDFAlgorithm,
        salt: String,
        iterations: Int? = nil,
        memoryKiB: Int? = nil,
        parallelism: Int? = nil
    ) {
        self.algorithm = algorithm
        self.salt = salt
        self.iterations = iterations
        self.memoryKiB = memoryKiB
        self.parallelism = parallelism
    }

    public static func pbkdf2SHA256(
        salt: String,
        iterations: Int = defaultPBKDF2Iterations
    ) -> VaultKDFParameters {
        VaultKDFParameters(algorithm: .pbkdf2SHA256, salt: salt, iterations: iterations)
    }

    public static func argon2id(
        salt: String,
        memoryKiB: Int,
        iterations: Int,
        parallelism: Int
    ) -> VaultKDFParameters {
        VaultKDFParameters(
            algorithm: .argon2id,
            salt: salt,
            iterations: iterations,
            memoryKiB: memoryKiB,
            parallelism: parallelism
        )
    }
}

public extension VaultKDFParameters {
    func validate() throws {
        guard let saltData = Base64URL.decode(salt), saltData.count >= 16 else {
            throw VaultRecoveryBundleError.invalidSalt
        }

        switch algorithm {
        case .pbkdf2SHA256:
            guard let iterations, iterations >= Self.minimumPBKDF2Iterations else {
                throw VaultRecoveryBundleError.invalidKDF
            }
        case .argon2id:
            guard let memoryKiB, memoryKiB >= Self.minimumArgon2MemoryKiB,
                  let iterations, iterations >= Self.minimumArgon2Iterations,
                  let parallelism, parallelism >= Self.minimumArgon2Parallelism else {
                throw VaultRecoveryBundleError.invalidKDF
            }
        }
    }
}

// MARK: - Errors

public enum VaultRecoveryBundleError: Error, Equatable {
    case unsupportedSchemaVersion(Int)
    case invalidKDF
    case invalidSalt
    case invalidNonce
    case invalidSealedPayload
}

// MARK: - Recovery bundle (ciphertext only)

/// Password-wrapped vault secrets. The server stores this as-is and cannot open it.
/// Plaintext lives only inside `sealed` and is readable only with the user's password.
/// Lifecycle: created with vault, replaced on password change
public struct VaultRecoveryBundle: Codable, Sendable, Equatable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public let vaultId: UUID
    public let kdf: VaultKDFParameters
    /// base64url(12 bytes).
    public let nonce: String
    /// base64url(ciphertext || GCM tag).
    public let sealed: String

    public init(
        vaultId: UUID,
        kdf: VaultKDFParameters,
        nonce: String,
        sealed: String,
        schemaVersion: Int = VaultRecoveryBundle.currentSchemaVersion
    ) {
        self.vaultId = vaultId
        self.kdf = kdf
        self.nonce = nonce
        self.sealed = sealed
        self.schemaVersion = schemaVersion
    }
}

public extension VaultRecoveryBundle {
    /// Server-side and client-side guard. Call before persisting or sending.
    func validate() throws {
        guard schemaVersion == Self.currentSchemaVersion else {
            throw VaultRecoveryBundleError.unsupportedSchemaVersion(schemaVersion)
        }
        try kdf.validate()
        do {
            try AEADValidation.validate(nonce: nonce, sealed: sealed)
        } catch AEADValidationError.invalidNonce {
            throw VaultRecoveryBundleError.invalidNonce
        } catch {
            throw VaultRecoveryBundleError.invalidSealedPayload
        }
    }
}

// MARK: - Request

/// “store (or replace) the recovery bundle for this vault.”
public struct UpsertVaultRecoveryBundleRequest: Codable, Sendable {
    public let bundle: VaultRecoveryBundle

    public init(bundle: VaultRecoveryBundle) {
        self.bundle = bundle
    }

    public func validate() throws {
        try bundle.validate()
    }
}
