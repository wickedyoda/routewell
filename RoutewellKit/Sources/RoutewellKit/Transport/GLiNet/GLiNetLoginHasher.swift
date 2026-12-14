import CryptoKit
import Foundation

/// The `challenge` result GL.iNet's router returns before login: which
/// crypt algorithm and salt to hash the password with, plus a nonce that
/// binds the login hash to this specific challenge.
public struct GLiNetChallenge: Sendable, Equatable {
    public let alg: Int
    public let salt: String
    public let nonce: String
    public let hashMethod: String?

    public init(alg: Int, salt: String, nonce: String, hashMethod: String?) {
        self.alg = alg
        self.salt = salt
        self.nonce = nonce
        self.hashMethod = hashMethod
    }

    /// Decodes a `challenge` RPC result. `alg` may arrive as an int or as a
    /// numeric string; every other field must be present as a string.
    public init(result: JSONValue) throws(GLiNetRPCError) {
        guard let alg = result["alg"]?.int else { throw .malformedResponse }
        guard let salt = result["salt"]?.string else { throw .malformedResponse }
        guard let nonce = result["nonce"]?.string else { throw .malformedResponse }
        self.alg = alg
        self.salt = salt
        self.nonce = nonce
        self.hashMethod = result["hash-method"]?.string
    }
}

/// Computes the login hash GL.iNet's `login` RPC expects: a Unix-crypt of
/// the password with the challenge's algorithm and salt, then a digest of
/// `username:crypt:nonce` using the challenge's hash method.
public enum GLiNetLoginHasher {
    /// The Unix-crypt string for the password under the challenge's algorithm
    /// and salt. This is the slow half of a login: sha256/sha512 crypt is
    /// deliberately expensive, and it does not need the challenge's nonce.
    public static func passwordCipher(password: String, challenge: GLiNetChallenge) throws(GLiNetRPCError) -> String {
        let salt = sanitizedSalt(challenge.salt)

        switch challenge.alg {
        case 1: return UnixCrypt.md5Crypt(password: password, salt: salt)
        case 5: return UnixCrypt.sha256Crypt(password: password, salt: salt)
        case 6: return UnixCrypt.sha512Crypt(password: password, salt: salt)
        default: throw .unsupportedAlgorithm(challenge.alg)
        }
    }

    /// The digest a `login` call sends: `username:cipher:nonce` under the
    /// challenge's hash method. Cheap, so it can be made against a fresh
    /// challenge's nonce at the last moment.
    public static func loginHash(username: String, cipher: String, challenge: GLiNetChallenge) throws(GLiNetRPCError) -> String {
        let material = Data("\(username):\(cipher):\(challenge.nonce)".utf8)
        switch challenge.hashMethod {
        case nil, "md5":
            return hexDigest(Insecure.MD5.hash(data: material))
        case "sha256":
            return hexDigest(SHA256.hash(data: material))
        case "sha512":
            return hexDigest(SHA512.hash(data: material))
        case let other?:
            throw .unsupportedHashMethod(other)
        }
    }

    /// Cipher and digest in one step, from a single challenge. The login
    /// client uses the two halves separately so the digest can be made from
    /// a challenge taken after the crypt has finished.
    public static func loginHash(username: String, password: String, challenge: GLiNetChallenge) throws(GLiNetRPCError) -> String
    {
        let cipher = try passwordCipher(password: password, challenge: challenge)
        return try loginHash(username: username, cipher: cipher, challenge: challenge)
    }

    /// Trims CR/LF and leading/trailing `$` from a salt the router sent us.
    private static func sanitizedSalt(_ salt: String) -> String {
        var trimmed = salt.trimmingCharacters(in: .init(charactersIn: "\r\n"))
        while trimmed.hasPrefix("$") { trimmed.removeFirst() }
        while trimmed.hasSuffix("$") { trimmed.removeLast() }
        return trimmed
    }

    private static func hexDigest<Digest: Sequence>(_ digest: Digest) -> String where Digest.Element == UInt8 {
        digest.map { String(format: "%02x", $0) }.joined()
    }
}
