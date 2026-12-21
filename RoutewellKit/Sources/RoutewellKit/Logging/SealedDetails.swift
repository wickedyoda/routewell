import CryptoKit
import Foundation

/// Seals the optional system-details file in a log export to the Routewell
/// diagnostics key. Each export generates a fresh ephemeral X25519 key and
/// derives a random one-time ChaChaPoly key from it and the recipient's
/// public key, so no key material travels in the archive and only the holder
/// of the private key (kept outside the app) can open the file.
public enum SealedDetails {
    public static let format = "routewell-sealed-v1"
    public static let fileName = "system-details.sealed.json"
    /// X25519 public key of the Routewell diagnostics key. The matching
    /// private key is kept in the owner's vault, never in this repository.
    public static let recipientPublicKeyBase64 = "Pk4bQ9VIgYX09mFxXpc2Wcz1K/eTrvtMQf5QP83QYx4="
    static let info = Data("Routewell diagnostics v1".utf8)

    struct Envelope: Codable {
        var format: String
        var ephemeralPublicKey: String
        var nonce: String
        var ciphertext: String
        var tag: String
    }

    public enum SealError: Error, Equatable { case invalidRecipientKey, invalidEnvelope, authenticationFailed }

    public static func seal(_ plaintext: Data, recipientPublicKeyBase64: String = recipientPublicKeyBase64) throws -> Data {
        guard let raw = Data(base64Encoded: recipientPublicKeyBase64),
            let recipient = try? Curve25519.KeyAgreement.PublicKey(rawRepresentation: raw)
        else { throw SealError.invalidRecipientKey }
        let ephemeral = Curve25519.KeyAgreement.PrivateKey()
        do {
            let shared = try ephemeral.sharedSecretFromKeyAgreement(with: recipient)
            let key = shared.hkdfDerivedSymmetricKey(
                using: SHA256.self, salt: Data(), sharedInfo: info, outputByteCount: 32)
            let sealed = try ChaChaPoly.seal(plaintext, using: key)
            let envelope = Envelope(
                format: format,
                ephemeralPublicKey: ephemeral.publicKey.rawRepresentation.base64EncodedString(),
                nonce: sealed.nonce.withUnsafeBytes { Data($0) }.base64EncodedString(),
                ciphertext: sealed.ciphertext.base64EncodedString(),
                tag: sealed.tag.base64EncodedString())
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            return try encoder.encode(envelope)
        } catch {
            throw SealError.invalidRecipientKey
        }
    }

    /// Opens an envelope with the raw X25519 private key (base64). Exposed so
    /// the scheme can be tested end to end; the app never sees the key.
    public static func open(_ envelopeData: Data, privateKeyBase64: String) throws -> Data {
        let envelope = try JSONDecoder().decode(Envelope.self, from: envelopeData)
        guard envelope.format == format,
            let ephemeralRaw = Data(base64Encoded: envelope.ephemeralPublicKey),
            let nonceRaw = Data(base64Encoded: envelope.nonce),
            let ciphertext = Data(base64Encoded: envelope.ciphertext),
            let tag = Data(base64Encoded: envelope.tag),
            let privateRaw = Data(base64Encoded: privateKeyBase64),
            let ephemeral = try? Curve25519.KeyAgreement.PublicKey(rawRepresentation: ephemeralRaw),
            let nonce = try? ChaChaPoly.Nonce(data: nonceRaw),
            let privateKey = try? Curve25519.KeyAgreement.PrivateKey(rawRepresentation: privateRaw)
        else { throw SealError.invalidEnvelope }
        do {
            let shared = try privateKey.sharedSecretFromKeyAgreement(with: ephemeral)
            let key = shared.hkdfDerivedSymmetricKey(
                using: SHA256.self, salt: Data(), sharedInfo: info, outputByteCount: 32)
            return try ChaChaPoly.open(
                ChaChaPoly.SealedBox(nonce: nonce, ciphertext: ciphertext, tag: tag), using: key)
        } catch {
            throw SealError.authenticationFailed
        }
    }
}
