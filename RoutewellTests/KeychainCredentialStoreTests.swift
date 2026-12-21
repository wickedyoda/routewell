import Foundation
import RoutewellKit
import Testing

@testable import Routewell

/// Runs in the ad-hoc signed test build, where the data-protection keychain is
/// unavailable (no keychain access group). The store must fall back to the
/// login keychain instead of reporting "Keychain access was denied".
@Test func keychainStoreRoundTripsWithoutAKeychainAccessGroup() async throws {
    let store = KeychainCredentialStore(namespace: "com.simonsolts.Routewell.tests")
    let reference = CredentialReference(profileID: UUID(), endpoint: "https://192.0.2.10:7443", kind: .routerPassword)
    try? await store.delete(reference)

    try await store.save(Data("correct horse".utf8), for: reference)
    let first = try await store.read(reference)
    #expect(first == Data("correct horse".utf8))

    try await store.save(Data("new secret".utf8), for: reference)
    let updated = try await store.read(reference)
    #expect(updated == Data("new secret".utf8))

    try await store.delete(reference)
    await #expect(throws: CredentialError.missing) {
        _ = try await store.read(reference)
    }
}
