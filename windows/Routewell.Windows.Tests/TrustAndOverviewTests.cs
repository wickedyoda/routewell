using System.Text.Json;
using Routewell.Windows.Core;
using Xunit;

namespace Routewell.Windows.Tests;

public class TrustAndOverviewTests
{
    [Fact]
    public void TrustEvaluatorAcceptsSystemTrustAndMatchingPin()
    {
        var stored = new TrustedEndpoint("router.lan", 443, "ABC", DateTimeOffset.UtcNow);
        Assert.Equal(TrustDecision.Trusted, TrustEvaluator.Decide(true, "DEF", stored));
        Assert.Equal(TrustDecision.Trusted, TrustEvaluator.Decide(false, "ABC", stored));
    }

    [Fact]
    public void TrustEvaluatorMarksNewAndChangedCertificates()
    {
        Assert.Equal(TrustDecision.UntrustedNew, TrustEvaluator.Decide(false, "ABC", null));
        var stored = new TrustedEndpoint("router.lan", 443, "ABC", DateTimeOffset.UtcNow);
        Assert.Equal(TrustDecision.UntrustedChanged, TrustEvaluator.Decide(false, "DEF", stored));
    }

    [Fact]
    public void TrustStorePersistsAndForgetsPins()
    {
        var path = Path.Combine(Path.GetTempPath(), $"routewell-trust-{Guid.NewGuid():N}.json");
        try
        {
            var endpoint = RouterEndpoint.Parse("10.0.84.1:7443");
            var store = new TrustStore(path);
            store.Save(endpoint, "abc");
            var reloaded = new TrustStore(path);
            Assert.Equal("abc", reloaded.Find(endpoint)?.Fingerprint);
            reloaded.Forget(endpoint);
            Assert.Null(new TrustStore(path).Find(endpoint));
        }
        finally
        {
            if (File.Exists(path)) File.Delete(path);
        }
    }

    [Fact]
    public void ParsesOverviewFromRouterPayloads()
    {
        using var info = JsonDocument.Parse("""
            {"model":"gl-xe300","firmware_version":"4.0.0","board_info":{"hostname":"router","model":"GL Technologies, Inc. AXT1800"}}
            """);
        using var status = JsonDocument.Parse("""
            {
              "network":[{"online":true,"up":true,"interface":"wan"}],
              "wifi":[{"guest":false,"ssid":"TestNet","up":true,"channel":36,"band":"5G"}],
              "client":[{"wireless_total":3,"cable_total":2}],
              "system":{"uptime":111,"memory_total":1000,"memory_free":400,"cpu":{"temperature":42.5},"load_average":[1.25,0.5,0.25]}
            }
            """);
        using var adGuard = JsonDocument.Parse("""{"enabled":true,"dns_enabled":true}""");

        var overview = RouterOverviewParser.Parse(info.RootElement, status.RootElement, adGuard.RootElement);
        Assert.Equal("GL Technologies, Inc. AXT1800", overview.Model);
        Assert.Equal("router", overview.Hostname);
        Assert.Equal("4.0.0", overview.Firmware);
        Assert.Equal(111, overview.UptimeSeconds);
        Assert.Equal(600, overview.MemoryUsedBytes);
        Assert.Equal(42.5, overview.CpuTemperatureCelsius);
        Assert.Equal(1.25, overview.LoadAverage1);
        Assert.True(overview.InternetOnline);
        Assert.Equal(3, overview.WirelessClients);
        Assert.Equal(2, overview.WiredClients);
        Assert.True(overview.AdGuardEnabled);
        Assert.True(overview.AdGuardDnsEnabled);
        var wifi = Assert.Single(overview.WifiNetworks);
        Assert.Equal("TestNet", wifi.Ssid);
        Assert.Equal("5G", wifi.Band);
        Assert.True(wifi.Up);
    }
}
