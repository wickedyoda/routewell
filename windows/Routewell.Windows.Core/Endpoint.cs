using System.Net;
using System.Text.RegularExpressions;

namespace Routewell.Windows.Core;

public sealed class EndpointParseException : Exception
{
    public EndpointParseException(string message) : base(message) { }
}

/// <summary>A validated GL.iNet router address. Routewell always connects over HTTPS.</summary>
public sealed record RouterEndpoint(string Host, int Port)
{
    public const int DefaultHttpsPort = 443;

    public bool IsIPv6 => Host.Contains(':', StringComparison.Ordinal);
    public string DisplayAddress => Port == DefaultHttpsPort
        ? (IsIPv6 ? $"[{Host}]" : Host)
        : $"{(IsIPv6 ? $"[{Host}]" : Host)}:{Port}";

    public string Key => $"{Host.ToLowerInvariant()}:{Port}";

    public Uri BaseUri
    {
        get
        {
            var host = IsIPv6 ? $"[{Host}]" : Host;
            var portSuffix = Port == DefaultHttpsPort ? string.Empty : $":{Port}";
            return new Uri($"https://{host}{portSuffix}/");
        }
    }

    public Uri RpcUri => new(BaseUri, "rpc");

    /// <summary>
    /// Parses an IP address or host name, optionally followed by :port. The
    /// scheme is optional and must be https; http is rejected.
    /// </summary>
    public static RouterEndpoint Parse(string? input)
    {
        var trimmed = (input ?? string.Empty).Trim();
        if (trimmed.Length == 0) throw new EndpointParseException("Enter the router's address.");
        if (trimmed.Any(char.IsWhiteSpace)) throw new EndpointParseException("The address cannot contain spaces.");
        if (trimmed.Contains('@', StringComparison.Ordinal))
            throw new EndpointParseException("Do not include a user name in the address.");

        var remainder = trimmed;
        if (remainder.StartsWith("https://", StringComparison.OrdinalIgnoreCase))
            remainder = remainder[8..];
        else if (remainder.StartsWith("http://", StringComparison.OrdinalIgnoreCase))
            throw new EndpointParseException("Routewell connects over HTTPS. Remove http:// from the address.");
        else if (remainder.Contains("://", StringComparison.Ordinal))
            throw new EndpointParseException("Only HTTPS addresses are supported.");

        if (remainder.Length == 0) throw new EndpointParseException("Enter the router's address.");

        string hostPart;
        string rest;
        var bracketed = false;
        if (remainder[0] == '[')
        {
            bracketed = true;
            var close = remainder.IndexOf(']');
            if (close < 0) throw new EndpointParseException("The IPv6 address is missing its closing bracket.");
            hostPart = remainder[1..close];
            rest = remainder[(close + 1)..];
        }
        else
        {
            var stop = remainder.IndexOfAny(['/', '?', '#', ':']);
            if (stop < 0)
            {
                hostPart = remainder;
                rest = string.Empty;
            }
            else
            {
                hostPart = remainder[..stop];
                rest = remainder[stop..];
            }
        }

        if (hostPart.Length == 0) throw new EndpointParseException("Enter the router's address.");

        var port = DefaultHttpsPort;
        if (rest.StartsWith(':'))
        {
            var afterColon = rest[1..];
            var stop = afterColon.IndexOfAny(['/', '?', '#']);
            var portText = stop < 0 ? afterColon : afterColon[..stop];
            if (portText.Length == 0 || !portText.All(c => c is >= '0' and <= '9'))
                throw new EndpointParseException("The port must be a number between 1 and 65535.");
            if (!int.TryParse(portText, out port) || port is < 1 or > 65535)
                throw new EndpointParseException("The port must be a number between 1 and 65535.");
            rest = stop < 0 ? string.Empty : afterColon[stop..];
        }

        if (rest is "")
        {
            // no path
        }
        else if (rest is "/")
        {
            // root path is accepted
        }
        else if (rest.StartsWith('/'))
        {
            throw new EndpointParseException("Enter only the router's address, without a path.");
        }
        else if (rest.StartsWith('?'))
        {
            throw new EndpointParseException("Enter only the router's address, without a query.");
        }
        else if (rest.StartsWith('#'))
        {
            throw new EndpointParseException("Enter only the router's address, without a fragment.");
        }
        else
        {
            throw new EndpointParseException("That does not look like a router address.");
        }

        if (bracketed)
        {
            if (!IPAddress.TryParse(hostPart, out var ip) || ip.AddressFamily != System.Net.Sockets.AddressFamily.InterNetworkV6)
                throw new EndpointParseException("That is not a valid IPv6 address.");
        }
        else if (IPAddress.TryParse(hostPart, out var ip))
        {
            if (ip.AddressFamily != System.Net.Sockets.AddressFamily.InterNetwork)
                throw new EndpointParseException("Put IPv6 addresses in square brackets, for example [fd00::1]:7443.");
        }
        else if (!IsValidHostname(hostPart))
        {
            throw new EndpointParseException("That is not a valid router address.");
        }

        return new RouterEndpoint(hostPart.ToLowerInvariant(), port);
    }

    private static bool IsValidHostname(string host)
    {
        if (host.Length is < 1 or > 253) return false;
        if (host.All(c => c is >= '0' and <= '9' or '.')) return false;
        if (host.Split('.').Any(label =>
                label.Length is < 1 or > 63 ||
                label[0] == '-' || label[^1] == '-' ||
                !Regex.IsMatch(label, "^[A-Za-z0-9-]+$")))
            return false;
        return true;
    }
}
