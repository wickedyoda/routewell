import CryptoKit
import Foundation
import Testing

@testable import RoutewellKit

@Test func sealedDetailsOpensWithItsRecipientsPrivateKeyOnly() throws {
    let recipient = Curve25519.KeyAgreement.PrivateKey()
    let publicKey = recipient.publicKey.rawRepresentation.base64EncodedString()
    let privateKey = recipient.privateKey.rawRepresentation.base64EncodedString()
    let plaintext = Data("{\"hostname\":\"example\"}".utf8)

    let envelope = try SealedDetails.seal(plaintext, recipientPublicKeyBase64: publicKey)
    let text = String(decoding: envelope, as: UTF8.self)
    #expect(text.contains(SealedDetails.format))
    #expect(!text.contains("example"))

    let opened = try SealedDetails.open(envelope, privateKeyBase64: privateKey)
    #expect(opened == plaintext)

    let stranger = Curve25519.KeyAgreement.PrivateKey().rawRepresentation.base64EncodedString()
    #expect(throws: SealedDetails.SealError.authenticationFailed) {
        _ = try SealedDetails.open(envelope, privateKeyBase64: stranger)
    }
}

@Test func everySealUsesAFreshKey() throws {
    let recipient = Curve25519.KeyAgreement.PrivateKey()
    let publicKey = recipient.publicKey.rawRepresentation.base64EncodedString()
    let one = try SealedDetails.seal(Data("same".utf8), recipientPublicKeyBase64: publicKey)
    let two = try SealedDetails.seal(Data("same".utf8), recipientPublicKeyBase64: publicKey)
    #expect(one != two)
}

@Test func productionRecipientKeySealsDetails() throws {
    let envelope = try SealedDetails.seal(Data("{}".utf8))
    let text = String(decoding: envelope, as: UTF8.self)
    #expect(text.contains(SealedDetails.format))
}
