import Foundation

/// Shared validation for AES-GCM sealed blobs as they appear on the wire:
/// the nonce travels beside `ciphertext || tag`, both base64url.
///
/// Envelope types keep their own flat fields and error enums; they delegate the
/// encoding/size checks here so the rules can never drift.
public enum AEADValidation {
    public static func validate(nonce: String, sealed: String) throws {
        guard let nonceData = Base64URL.decode(nonce),
              nonceData.count == VaultAPIContract.nonceByteCount else {
            throw AEADValidationError.invalidNonce
        }
        guard let sealedData = Base64URL.decode(sealed),
              sealedData.count >= VaultAPIContract.minSealedByteCount,
              sealedData.count <= VaultAPIContract.maxSealedByteCount else {
            throw AEADValidationError.invalidSealedPayload
        }
    }
}

public enum AEADValidationError: Error, Equatable {
    case invalidNonce
    case invalidSealedPayload
}
