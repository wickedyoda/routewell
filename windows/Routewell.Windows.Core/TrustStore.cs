using System.Text.Json;

namespace Routewell.Windows.Core;

public enum TrustDecision
{
    Trusted,
    UntrustedNew,
    UntrustedChanged,
}

public sealed record TrustedEndpoint(string Host, int Port, string Fingerprint, DateTimeOffset ApprovedAt);

public sealed class TrustStore
{
    private readonly string _path;
    private readonly Dictionary<string, TrustedEndpoint> _entries = new(StringComparer.OrdinalIgnoreCase);
    private readonly object _gate = new();

    public TrustStore(string? path = null)
    {
        _path = path ?? Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            "Routewell",
            "trust.json");
        Load();
    }

    public TrustedEndpoint? Find(RouterEndpoint endpoint)
    {
        lock (_gate)
        {
            return _entries.TryGetValue(endpoint.Key, out var entry) ? entry : null;
        }
    }

    public void Save(RouterEndpoint endpoint, string fingerprint)
    {
        lock (_gate)
        {
            _entries[endpoint.Key] = new TrustedEndpoint(
                endpoint.Host, endpoint.Port, fingerprint, DateTimeOffset.UtcNow);
            Persist();
        }
    }

    public void Forget(RouterEndpoint endpoint)
    {
        lock (_gate)
        {
            if (_entries.Remove(endpoint.Key)) Persist();
        }
    }

    private void Load()
    {
        try
        {
            if (!File.Exists(_path)) return;
            var entries = JsonSerializer.Deserialize<List<TrustedEndpoint>>(File.ReadAllText(_path)) ?? [];
            foreach (var entry in entries)
            {
                var key = $"{entry.Host.ToLowerInvariant()}:{entry.Port}";
                _entries[key] = entry;
            }
        }
        catch (Exception)
        {
            // A corrupt trust file is treated as empty; the next connection
            // asks the person to confirm the certificate again.
        }
    }

    private void Persist()
    {
        var directory = Path.GetDirectoryName(_path);
        if (!string.IsNullOrEmpty(directory)) Directory.CreateDirectory(directory);
        var json = JsonSerializer.Serialize(_entries.Values.OrderBy(e => e.Host).ThenBy(e => e.Port));
        File.WriteAllText(_path, json);
    }
}

public static class TrustEvaluator
{
    /// <summary>System-trusted certificates pass; otherwise a pinned fingerprint must match.</summary>
    public static TrustDecision Decide(bool systemTrustSucceeded, string leafFingerprint, TrustedEndpoint? stored)
    {
        if (systemTrustSucceeded) return TrustDecision.Trusted;
        if (stored is null) return TrustDecision.UntrustedNew;
        return string.Equals(stored.Fingerprint, leafFingerprint, StringComparison.OrdinalIgnoreCase)
            ? TrustDecision.Trusted
            : TrustDecision.UntrustedChanged;
    }
}
