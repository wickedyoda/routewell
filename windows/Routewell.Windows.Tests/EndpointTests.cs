using Routewell.Windows.Core;
using Xunit;

namespace Routewell.Windows.Tests;

public class EndpointTests
{
    [Theory]
    [InlineData("10.0.84.1:7443", "10.0.84.1", 7443)]
    [InlineData("https://10.0.84.1:7443", "10.0.84.1", 7443)]
    [InlineData("router.lan", "router.lan", 443)]
    [InlineData("192.168.8.1/", "192.168.8.1", 443)]
    [InlineData("[fd00::1]:7443", "fd00::1", 7443)]
    public void ParsesValidAddresses(string input, string host, int port)
    {
        var endpoint = RouterEndpoint.Parse(input);
        Assert.Equal(host, endpoint.Host);
        Assert.Equal(port, endpoint.Port);
        Assert.Equal(port == 443 ? $"https://{(host.Contains(':') ? $"[{host}]" : host)}/" : $"https://{(host.Contains(':') ? $"[{host}]" : host)}:{port}/",
            endpoint.BaseUri.ToString());
    }

    [Theory]
    [InlineData("")]
    [InlineData("http://10.0.84.1:7443")]
    [InlineData("ftp://10.0.84.1")]
    [InlineData("user:pass@10.0.84.1")]
    [InlineData("10.0.84.1:0")]
    [InlineData("10.0.84.1:65536")]
    [InlineData("10.0.84.1:abc")]
    [InlineData("10.0.84.1/rpc")]
    [InlineData("10.0.84.1?x=1")]
    [InlineData("300.1.1.1")]
    [InlineData("fd00::1")]
    public void RejectsInvalidAddresses(string input)
    {
        Assert.Throws<EndpointParseException>(() => RouterEndpoint.Parse(input));
    }

    [Fact]
    public void RejectsWhitespace()
    {
        Assert.Throws<EndpointParseException>(() => RouterEndpoint.Parse("router.lan :443"));
    }
}
