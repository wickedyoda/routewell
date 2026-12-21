using System.Collections.ObjectModel;
using System.IO;
using System.IO.Compression;
using System.Text;
using System.Windows;
using System.Windows.Controls;
using Microsoft.Win32;
using Routewell.Windows.Core;

namespace Routewell.Windows;

public partial class MainWindow : Window
{
    private const string AppVersion = "1.0.0-beta";
    private readonly SettingsStore _settingsStore = new();
    private readonly TrustStore _trustStore = new();
    private readonly ObservableCollection<string> _activity = [];
    private readonly AppSettings _settings;
    private RouterRpcClient? _rpc;
    private RouterEndpoint? _endpoint;

    public MainWindow()
    {
        InitializeComponent();
        ActivityList.ItemsSource = _activity;
        _settings = _settingsStore.Load();
        AddressBox.Text = _settings.Address;
        RememberBox.IsChecked = _settings.RememberPassword;
        if (_settings.RememberPassword)
            PasswordBox.Password = SettingsStore.Unprotect(_settings.ProtectedPassword);
        SetupStatus.Text = "";
    }

    private void AddLog(string message)
    {
        void append()
        {
            _activity.Add($"{DateTime.Now:HH:mm:ss}  {message}");
            while (_activity.Count > 200) _activity.RemoveAt(0);
        }
        if (Dispatcher.CheckAccess()) append();
        else Dispatcher.Invoke(append);
    }

    private async void Connect_Click(object sender, RoutedEventArgs e)
    {
        SetupStatus.Text = "";
        ConnectButton.IsEnabled = false;
        try
        {
            var endpoint = RouterEndpoint.Parse(AddressBox.Text);
            var password = PasswordBox.Password;
            if (password.Length == 0)
            {
                SetupStatus.Text = "Enter the router password.";
                return;
            }

            _activity.Clear();
            var http = RouterHttpClientFactory.Create(endpoint, _trustStore, AskTrust);
            _rpc = new RouterRpcClient(endpoint, "root", _ => Task.FromResult(password), http, AddLog);
            _endpoint = endpoint;
            AddLog("Connecting to router.");

            await _rpc.SessionIdAsync();
            await RefreshAsync();

            _settings.Address = endpoint.DisplayAddress;
            _settings.RememberPassword = RememberBox.IsChecked == true;
            _settings.ProtectedPassword = _settings.RememberPassword ? SettingsStore.Protect(password) : "";
            _settingsStore.Save(_settings);

            SetupPanel.Visibility = Visibility.Collapsed;
            MainPanel.Visibility = Visibility.Visible;
            NavList.SelectedIndex = 0;
            SelectPage(0);
        }
        catch (EndpointParseException ex)
        {
            SetupStatus.Text = ex.Message;
        }
        catch (RouterRpcException ex)
        {
            SetupStatus.Text = ex.Kind switch
            {
                RouterRpcErrorKind.AccessDenied => "The router rejected the password. Check it and try again.",
                RouterRpcErrorKind.LoginPaused => "The router paused sign-in after repeated attempts. Wait about a minute and try again.",
                RouterRpcErrorKind.HttpStatus => ex.Message,
                RouterRpcErrorKind.Transport => "Could not reach the router. Check the address, port, and that this PC is on the router's network.",
                RouterRpcErrorKind.CredentialUnavailable => "The router password is unavailable.",
                _ => "The router did not answer as expected: " + ex.Message,
            };
        }
        catch (Exception ex)
        {
            SetupStatus.Text = "Could not connect: " + ex.Message;
        }
        finally
        {
            ConnectButton.IsEnabled = true;
        }
    }

    private bool AskTrust(CertificatePrompt prompt)
    {
        bool ask()
        {
            var text = prompt.Decision == TrustDecision.UntrustedChanged
                ? $"The router's certificate has changed.\n\n" +
                  $"Address: {prompt.Endpoint.DisplayAddress}\n" +
                  $"Previous SHA-256: {FormatFingerprint(prompt.StoredFingerprint)}\n" +
                  $"New SHA-256: {FormatFingerprint(prompt.Fingerprint)}\n\n" +
                  "Trust the new certificate? Only do this if you expected a router reset or firmware reinstall."
                : $"Trust this router's certificate?\n\n" +
                  $"Address: {prompt.Endpoint.DisplayAddress}\n" +
                  $"SHA-256: {FormatFingerprint(prompt.Fingerprint)}\n\n" +
                  "Confirm this is your router before continuing.";
            return MessageBox.Show(this, text, "Routewell · Certificate", MessageBoxButton.YesNo,
                MessageBoxImage.Warning, MessageBoxResult.No) == MessageBoxResult.Yes;
        }
        return Dispatcher.CheckAccess() ? ask() : Dispatcher.Invoke(ask);
    }

    private static string FormatFingerprint(string? fingerprint)
    {
        if (string.IsNullOrEmpty(fingerprint)) return "(none)";
        var hex = fingerprint.Replace(":", "", StringComparison.Ordinal).ToUpperInvariant();
        var parts = new List<string>();
        for (var i = 0; i + 1 < hex.Length; i += 2) parts.Add(hex.Substring(i, 2));
        return string.Join(':', parts);
    }

    private async Task RefreshAsync()
    {
        if (_rpc is null) return;
        PageSubtitle.Text = "Refreshing…";
        try
        {
            var overview = await RouterOverviewService.ReadAsync(_rpc);
            UpdateOverview(overview);
            LastRefreshText.Text = $"Last refreshed {DateTime.Now:HH:mm:ss}";
            PageSubtitle.Text = _endpoint is null ? "" : "Connected · " + _endpoint.DisplayAddress;
        }
        catch (RouterRpcException ex)
        {
            PageSubtitle.Text = "Refresh failed: " + ex.Message;
        }
        catch (Exception ex)
        {
            PageSubtitle.Text = "Refresh failed: " + ex.Message;
        }
    }

    private void UpdateOverview(RouterOverview overview)
    {
        SidebarSubtitle.Text = $"{overview.Model}\n{overview.Hostname}".Trim();
        ModelText.Text = "Model: " + overview.Model;
        FirmwareText.Text = "Firmware: " + overview.Firmware;
        HostnameText.Text = "Host name: " + (overview.Hostname.Length > 0 ? overview.Hostname : "Unknown");
        InternetText.Text = "Internet: " + overview.InternetOnline switch
        {
            true => "Online",
            false => "Offline",
            null => "Unknown",
        };
        UptimeText.Text = "Uptime: " + FormatUptime(overview.UptimeSeconds);
        MemoryText.Text = overview.MemoryUsedBytes is { } used && overview.MemoryTotalBytes is { } total
            ? $"Memory: {FormatBytes(used)} used of {FormatBytes(total)}"
            : "Memory: Unknown";
        TemperatureText.Text = overview.CpuTemperatureCelsius is { } temperature
            ? $"CPU temperature: {temperature:0.0} °C"
            : "CPU temperature: Unknown";
        LoadText.Text = overview.LoadAverage1 is { } load
            ? $"Load average (1 min): {load:0.00}"
            : "Load average: Unknown";
        var wireless = overview.WirelessClients is { } w ? w.ToString() : "?";
        var wired = overview.WiredClients is { } c ? c.ToString() : "?";
        ClientsText.Text = $"Clients: {wireless} wireless, {wired} wired";
        AdGuardText.Text = "AdGuard Home: " + overview.AdGuardEnabled switch
        {
            true => overview.AdGuardDnsEnabled == true ? "Enabled · handling DNS" : "Enabled",
            false => "Off or not installed",
            null => "Unknown",
        };
        WifiText.Text = overview.WifiNetworks.Count == 0
            ? "No Wi-Fi networks reported."
            : string.Join("\n", overview.WifiNetworks.Select(n =>
                $"• {n.Ssid} — {n.Band} — {(n.Up ? "up" : "down")}"));
    }

    private static string FormatUptime(int? seconds)
    {
        if (seconds is null or < 0) return "Unknown";
        var span = TimeSpan.FromSeconds(seconds.Value);
        if (span.TotalDays >= 1) return $"{(int)span.TotalDays}d {span.Hours}h {span.Minutes}m";
        if (span.TotalHours >= 1) return $"{span.Hours}h {span.Minutes}m";
        return $"{span.Minutes}m {span.Seconds}s";
    }

    private static string FormatBytes(long bytes)
    {
        if (bytes >= 1024L * 1024 * 1024) return $"{bytes / (1024.0 * 1024 * 1024):0.0} GB";
        if (bytes >= 1024L * 1024) return $"{bytes / (1024.0 * 1024):0.0} MB";
        if (bytes >= 1024) return $"{bytes / 1024.0:0.0} KB";
        return $"{bytes} B";
    }

    private async void Refresh_Click(object sender, RoutedEventArgs e) => await RefreshAsync();

    private async void Disconnect_Click(object sender, RoutedEventArgs e)
    {
        if (_rpc is not null)
        {
            try { await _rpc.LogoutAsync(); } catch (Exception) { }
            _rpc.Dispose();
            _rpc = null;
        }
        _endpoint = null;
        MainPanel.Visibility = Visibility.Collapsed;
        SetupPanel.Visibility = Visibility.Visible;
        SetupStatus.Text = "";
    }

    private void NavList_SelectionChanged(object sender, SelectionChangedEventArgs e)
    {
        if (!IsLoaded && MainPanel.Visibility != Visibility.Visible) return;
        if (NavList.SelectedIndex >= 0) SelectPage(NavList.SelectedIndex);
    }

    private void SelectPage(int index)
    {
        if (OverviewPanel is null || PlaceholderPanel is null || DiagnosticsPanel is null) return;
        OverviewPanel.Visibility = Visibility.Collapsed;
        PlaceholderPanel.Visibility = Visibility.Collapsed;
        DiagnosticsPanel.Visibility = Visibility.Collapsed;
        switch (index)
        {
            case 0:
                PageTitle.Text = "Overview";
                PageSubtitle.Text = _endpoint is null ? "" : "Connected · " + _endpoint.DisplayAddress;
                OverviewPanel.Visibility = Visibility.Visible;
                break;
            case 5:
                PageTitle.Text = "Diagnostics";
                PageSubtitle.Text = "Session log and export";
                DiagnosticsPanel.Visibility = Visibility.Visible;
                break;
            default:
                PageTitle.Text = index switch { 1 => "Wi-Fi", 2 => "Clients", 3 => "AdGuard Home", 4 => "Network", _ => "Routewell" };
                PageSubtitle.Text = "Coming next in the Windows beta";
                PlaceholderText.Text = index switch
                {
                    1 => "Wi-Fi editing and the 2.4/5/6 GHz air map are next. This first Windows beta shows the Wi-Fi networks reported by the router on Overview.",
                    2 => "The Clients screen is next. This first Windows beta shows wireless and wired client counts on Overview.",
                    3 => "AdGuard Home settings, filters, and the live Query Log are next. This first Windows beta reports whether AdGuard Home is enabled on Overview.",
                    4 => "The Network screen (map, DHCP, ports, health, quality) is next. Ports will also use SSH in a later beta.",
                    _ => "This screen is next.",
                };
                PlaceholderPanel.Visibility = Visibility.Visible;
                break;
        }
    }

    private void ExportLogs_Click(object sender, RoutedEventArgs e)
    {
        var dialog = new SaveFileDialog
        {
            Title = "Export Routewell logs",
            Filter = "Zip archive (*.zip)|*.zip",
            FileName = $"Routewell-Logs-{DateTime.Now:yyyy-MM-dd-HHmm}.zip",
        };
        if (dialog.ShowDialog(this) != true) return;
        try
        {
            using var stream = File.Create(dialog.FileName);
            using var archive = new ZipArchive(stream, ZipArchiveMode.Create);
            WriteEntry(archive, "README.txt",
                "Routewell for Windows session diagnostics. app-info.txt has the app version and Windows version. " +
                "session-log.txt has this session's redacted activity log. It contains no passwords or router addresses.\n");
            WriteEntry(archive, "app-info.txt",
                $"app: Routewell for Windows\nversion: {AppVersion}\nwindows: {Environment.OSVersion.VersionString}\n");
            WriteEntry(archive, "session-log.txt", string.Join("\n", _activity) + "\n");
            ExportStatus.Text = "Logs saved to " + Path.GetFileName(dialog.FileName) + ".";
        }
        catch (Exception ex)
        {
            ExportStatus.Text = "The log archive could not be saved: " + ex.Message;
        }
    }

    private static void WriteEntry(ZipArchive archive, string name, string text)
    {
        var entry = archive.CreateEntry(name);
        using var writer = new StreamWriter(entry.Open(), new UTF8Encoding(false));
        writer.Write(text);
    }

    private void Window_Closing(object? sender, System.ComponentModel.CancelEventArgs e)
    {
        if (_rpc is null) return;
        try
        {
            using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(2));
            _rpc.LogoutAsync(cts.Token).GetAwaiter().GetResult();
            _rpc.Dispose();
        }
        catch (Exception)
        {
            // Closing never blocks on logout.
        }
        _rpc = null;
    }
}
