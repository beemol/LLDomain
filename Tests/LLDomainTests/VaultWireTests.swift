import Foundation
import Testing
@testable import LLDomain

@Suite("Vault wire types")
struct VaultWireTests {

    private func makeEnvelope(
        recordId: String = "abcdefghijklmnopqrstuvwx",
        nonceByteCount: Int = VaultAPIContract.nonceByteCount,
        sealedByteCount: Int = 64
    ) -> VaultRecordEnvelope {
        VaultRecordEnvelope(
            recordId: recordId,
            keyVersion: 1,
            recordVersion: 3,
            nonce: Base64URL.encode(Data(repeating: 7, count: nonceByteCount)),
            sealed: Base64URL.encode(Data(repeating: 9, count: sealedByteCount)),
            deleted: false
        )
    }

    @Test("Round-trips through JSON")
    func roundTrip() throws {
        let envelope = makeEnvelope()
        let data = try JSONEncoder().encode(envelope)
        let decoded = try JSONDecoder().decode(VaultRecordEnvelope.self, from: data)
        #expect(decoded == envelope)
    }

    @Test("Rejects bad nonce length")
    func badNonce() {
        let envelope = makeEnvelope(nonceByteCount: 8)
        #expect(throws: VaultWireValidationError.invalidNonce) { try envelope.validate() }
    }

    @Test("Rejects oversized sealed payload")
    func oversizedPayload() {
        let envelope = makeEnvelope(sealedByteCount: VaultAPIContract.maxSealedByteCount + 1)
        #expect(throws: VaultWireValidationError.invalidSealedPayload) { try envelope.validate() }
    }

    @Test("Rejects malformed record IDs")
    func badRecordID() {
        let envelope = makeEnvelope(recordId: "not valid/id!")
        #expect(throws: VaultWireValidationError.invalidRecordID) { try envelope.validate() }
    }

    @Test("Accepts a tombstone with a sealed payload")
    func tombstone() throws {
        var envelope = makeEnvelope()
        envelope = VaultRecordEnvelope(
            recordId: envelope.recordId,
            keyVersion: envelope.keyVersion,
            recordVersion: envelope.recordVersion + 1,
            nonce: envelope.nonce,
            sealed: envelope.sealed,
            deleted: true
        )
        try envelope.validate()
    }

    @Test("base64url round-trips arbitrary bytes")
    func base64URLRoundTrip() {
        let data = Data((0..<40).map { UInt8($0) })
        let encoded = Base64URL.encode(data)
        #expect(!encoded.contains("+") && !encoded.contains("/") && !encoded.contains("="))
        #expect(Base64URL.decode(encoded) == data)
    }

    @Test("Error codes are stable")
    func stableErrorCodes() {
        #expect(VaultAPIErrorCode.unauthorized.rawValue == "unauthorized")
        #expect(VaultAPIErrorCode.notFound.rawValue == "notFound")
        #expect(VaultAPIErrorCode.conflict.rawValue == "conflict")
        #expect(VaultAPIErrorCode.invalidRequest.rawValue == "invalidRequest")
        #expect(VaultAPIErrorCode.payloadTooLarge.rawValue == "payloadTooLarge")
        #expect(VaultAPIErrorCode.unsupportedSchema.rawValue == "unsupportedSchema")
        #expect(VaultAPIErrorCode.internalError.rawValue == "internal")
    }
}
