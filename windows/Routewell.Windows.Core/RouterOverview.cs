using System.Text.Json;

namespace Routewell.Windows.Core;

public sealed record WifiNetworkInfo(string Ssid, string Band, bool Up);

public sealed class RouterOverview
{
    public string Model { get; init; } = "Unknown";
    public string Hostname { get; init; } = "";
    public string Firmware { get; init; } = "Unknown";
    public int? UptimeSeconds { get; init; }
    public long? MemoryTotalBytes { get; init; }
    public long? MemoryFreeBytes { get; init; }
    public double? CpuTemperatureCelsius { get; init; }
    public double? LoadAverage1 { get; init; }
    public bool? InternetOnline { get; init; }
    public int? WirelessClients { get; init; }
    public int? WiredClients { get; init; }
    public bool? AdGuardEnabled { get; init; }
    public bool? AdGuardDnsEnabled { get; init; }
    public IReadOnlyList<WifiNetworkInfo> WifiNetworks { get; init; } = [];

    public long? MemoryUsedBytes =>
        MemoryTotalBytes is null || MemoryFreeBytes is null ? null : Math.Max(0, MemoryTotalBytes.Value - MemoryFreeBytes.Value);
}

public static class RouterOverviewParser
{
    public static RouterOverview Parse(JsonElement info, JsonElement status, JsonElement? adGuard)
    {
        var system = status.TryGetProperty("system", out var systemElement) && systemElement.ValueKind == JsonValueKind.Object
            ? systemElement
            : default;
        var board = info.TryGetProperty("board_info", out var boardElement) && boardElement.ValueKind == JsonValueKind.Object
            ? boardElement
            : default;

        var model = String(board, "model") ?? String(info, "model") ?? "Unknown";
        var hostname = String(board, "hostname") ?? "";
        var firmware = String(info, "firmware_version") ?? "Unknown";

        var online = false;
        if (status.TryGetProperty("network", out var networkElement) && networkElement.ValueKind == JsonValueKind.Array)
        {
            foreach (var interfaceElement in networkElement.EnumerateArray())
            {
                if (Bool(interfaceElement, "online") == true)
                {
                    online = true;
                    break;
                }
            }
        }

        var wirelessClients = (int?)null;
        var wiredClients = (int?)null;
        if (status.TryGetProperty("client", out var clientArray) && clientArray.ValueKind == JsonValueKind.Array &&
            clientArray.GetArrayLength() > 0)
        {
            var first = clientArray[0];
            wirelessClients = (int?)Numeric(first, "wireless_total");
            wiredClients = (int?)Numeric(first, "cable_total");
        }

        var wifi = new List<WifiNetworkInfo>();
        if (status.TryGetProperty("wifi", out var wifiElement) && wifiElement.ValueKind == JsonValueKind.Array)
        {
            foreach (var entry in wifiElement.EnumerateArray())
            {
                var ssid = String(entry, "ssid");
                if (string.IsNullOrWhiteSpace(ssid)) continue;
                wifi.Add(new WifiNetworkInfo(ssid, String(entry, "band") ?? "", Bool(entry, "up") == true));
            }
        }

        bool? adGuardEnabled = null;
        bool? adGuardDnsEnabled = null;
        if (adGuard is { ValueKind: JsonValueKind.Object } ag)
        {
            adGuardEnabled = Bool(ag, "enabled");
            adGuardDnsEnabled = Bool(ag, "dns_enabled");
        }

        return new RouterOverview
        {
            Model = model,
            Hostname = hostname,
            Firmware = firmware,
            UptimeSeconds = (int?)Numeric(system, "uptime"),
            MemoryTotalBytes = (long?)Numeric(system, "memory_total"),
            MemoryFreeBytes = (long?)Numeric(system, "memory_free"),
            CpuTemperatureCelsius = system.ValueKind == JsonValueKind.Object &&
                                    system.TryGetProperty("cpu", out var cpu) && cpu.ValueKind == JsonValueKind.Object
                ? Numeric(cpu, "temperature")
                : null,
            LoadAverage1 = LoadAverage1(system),
            InternetOnline = online,
            WirelessClients = wirelessClients,
            WiredClients = wiredClients,
            AdGuardEnabled = adGuardEnabled,
            AdGuardDnsEnabled = adGuardDnsEnabled,
            WifiNetworks = wifi,
        };
    }

    private static double? LoadAverage1(JsonElement system)
    {
        if (system.ValueKind != JsonValueKind.Object ||
            !system.TryGetProperty("load_average", out var load) || load.ValueKind != JsonValueKind.Array ||
            load.GetArrayLength() == 0)
            return null;
        var first = load[0];
        return first.ValueKind == JsonValueKind.Number ? first.GetDouble()
            : first.ValueKind == JsonValueKind.String && double.TryParse(first.GetString(), out var parsed) ? parsed
            : null;
    }

    private static string? String(JsonElement element, string name)
        => element.ValueKind == JsonValueKind.Object &&
           element.TryGetProperty(name, out var value) && value.ValueKind == JsonValueKind.String
            ? value.GetString()
            : null;

    private static bool? Bool(JsonElement element, string name)
    {
        if (element.ValueKind != JsonValueKind.Object || !element.TryGetProperty(name, out var value)) return null;
        return value.ValueKind switch
        {
            JsonValueKind.True => true,
            JsonValueKind.False => false,
            _ => null,
        };
    }

    private static double? Numeric(JsonElement element, string name)
    {
        if (element.ValueKind != JsonValueKind.Object || !element.TryGetProperty(name, out var value)) return null;
        return value.ValueKind switch
        {
            JsonValueKind.Number when value.TryGetDouble(out var number) => number,
            JsonValueKind.String when double.TryParse(value.GetString(), out var number) => number,
            _ => null,
        };
    }
}

public static class RouterOverviewService
{
    public static async Task<RouterOverview> ReadAsync(
        RouterRpcClient rpc,
        CancellationToken cancellationToken = default)
    {
        var info = await rpc.CallAsync("system", "get_info", null, cancellationToken).ConfigureAwait(false);
        var status = await rpc.CallAsync("system", "get_status", null, cancellationToken).ConfigureAwait(false);
        JsonElement? adGuard = null;
        try
        {
            adGuard = await rpc.CallAsync("adguardhome", "get_config", null, cancellationToken).ConfigureAwait(false);
        }
        catch (RouterRpcException ex) when (ex.Kind is RouterRpcErrorKind.MethodNotFound or RouterRpcErrorKind.AccessDenied)
        {
            // AdGuard Home is optional or disabled.
        }
        return RouterOverviewParser.Parse(info, status, adGuard);
    }
}
