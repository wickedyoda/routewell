import Observation
import RoutewellKit

@MainActor @Observable
final class SessionController {
    private(set) var expectedToken: SessionToken?
    private(set) var switching = false
    private(set) var lease: SessionLease?
    private(set) var setupFailed = false
    let routerSession = RouterSession()
    private var revision: UInt64 = 0

    var isReady: Bool { !switching && lease?.token == expectedToken && lease != nil }

    /// Drops the active lease and closes it, so its router login session is
    /// released before anything that needs it (the certificate pin, the
    /// saved password) is taken away.
    func disconnect(model: AppModel, refresh: RefreshController) async {
        revision += 1
        expectedToken = nil
        let previous = lease
        lease = nil
        switching = false
        setupFailed = false
        refresh.cancelForSwitch()
        model.clearSession()
        await previous?.backend.close()
    }

    @discardableResult
    func switchProfile(
        _ profileID: String, model: AppModel, refresh: RefreshController,
        build: @escaping @Sendable (SessionToken) async throws -> SessionLease
    ) -> Task<Void, Never> {
        // Invalidate presentation and cancel old work before the first suspension.
        revision += 1
        let token = SessionToken(profileID: profileID, revision: revision)
        expectedToken = token
        switching = true
        let previous = lease
        lease = nil
        setupFailed = false
        model.clearSession()
        refresh.cancelForSwitch()
        return Task {
            // The replaced lease's router session is closed, but the new one
            // does not wait on it: a slow router must not hold up the switch.
            if let previous {
                Task { await previous.backend.close() }
            }
            do {
                try await routerSession.beginRevision(token)
                let candidate = try await build(token)
                guard expectedToken == token else {
                    await candidate.backend.close()
                    return
                }
                do {
                    try await routerSession.installLease(candidate)
                } catch {
                    await candidate.backend.close()
                    throw error
                }
                guard expectedToken == token else {
                    await candidate.backend.close()
                    return
                }
                lease = candidate
                switching = false
                refresh.sessionReady()
            } catch {
                guard expectedToken == token else { return }
                switching = false
                setupFailed = true
            }
        }
    }
}
