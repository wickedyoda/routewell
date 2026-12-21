using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace Routewell.Windows;

public sealed class AppSettings
{
    public string Address { get; set; } = "";
    public bool RememberPassword { get; set; } = true;
    public string ProtectedPassword { get; set; } = "";
}

/// <summary>
/// Local settings for the Windows app. The router password is protected with
/// Windows DPAPI for the current user; it is never written in plain text.
/// </summary>
public sealed class SettingsStore
{
    private static readonly byte[] Entropy = Encoding.UTF8.GetBytes("Routewell.Windows.1");
    private readonly string _path;

    public SettingsStore(string? directory = null)
    {
        _path = Path.Combine(
            directory ?? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Routewell"),
            "settings.json");
    }

    public AppSettings Load()
    {
        try
        {
            if (!File.Exists(_path)) return new AppSettings();
            return JsonSerializer.Deserialize<AppSettings>(File.ReadAllText(_path)) ?? new AppSettings();
        }
        catch (Exception)
        {
            return new AppSettings();
        }
    }

    public void Save(AppSettings settings)
    {
        var directory = Path.GetDirectoryName(_path);
        if (!string.IsNullOrEmpty(directory)) Directory.CreateDirectory(directory);
        File.WriteAllText(_path, JsonSerializer.Serialize(settings));
    }

    public static string Protect(string password)
    {
        if (password.Length == 0) return "";
        var protectedBytes = ProtectedData.Protect(Encoding.UTF8.GetBytes(password), Entropy, DataProtectionScope.CurrentUser);
        return Convert.ToBase64String(protectedBytes);
    }

    public static string Unprotect(string protectedText)
    {
        if (string.IsNullOrEmpty(protectedText)) return "";
        try
        {
            var bytes = Convert.FromBase64String(protectedText);
            var plain = ProtectedData.Unprotect(bytes, Entropy, DataProtectionScope.CurrentUser);
            return Encoding.UTF8.GetString(plain);
        }
        catch (Exception)
        {
            return "";
        }
    }
}
