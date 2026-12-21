using System.Text.Json;
using Routewell.Windows.Core;
using Xunit;

namespace Routewell.Windows.Tests;

public class LoginHasherTests
{
    private static GLiNetChallenge Challenge(int alg = 5, string salt = "salt", string nonce = "nonce", string? hashMethod = "sha256")
        => new(alg, salt, nonce, hashMethod);

    [Fact]
    public void ParsesChallengeWithNumericAndStringAlgorithms()
    {
        using var numberDocument = JsonDocument.Parse("""{"alg":5,"salt":"abc","nonce":"n","hash-method":"sha256"}""");
        var first = GLiNetChallenge.FromResult(numberDocument.RootElement);
        Assert.Equal(5, first.Alg);
        Assert.Equal("abc", first.Salt);
        Assert.Equal("n", first.Nonce);
        Assert.Equal("sha256", first.HashMethod);

        using var stringDocument = JsonDocument.Parse("""{"alg":"6","salt":"abc","nonce":"n"}""");
        var second = GLiNetChallenge.FromResult(stringDocument.RootElement);
        Assert.Equal(6, second.Alg);
        Assert.Null(second.HashMethod);
    }

    [Theory]
    [InlineData(1, "$1$")]
    [InlineData(5, "$5$")]
    [InlineData(6, "$6$")]
    public void ProducesUnixCryptForSupportedAlgorithms(int alg, string prefix)
    {
        var cipher = GLiNetLoginHasher.PasswordCipher("correct horse", Challenge(alg));
        Assert.StartsWith(prefix, cipher);
    }

    [Fact]
    public void RejectsUnsupportedAlgorithm()
    {
        Assert.Throws<RouterRpcException>(() => GLiNetLoginHasher.PasswordCipher("pw", Challenge(99)));
    }

    [Fact]
    public void SupportsMd5Sha256AndSha512Digests()
    {
        Assert.Equal(32, GLiNetLoginHasher.LoginHash("root", "cipher", Challenge(hashMethod: null)).Length);
        Assert.Equal(32, GLiNetLoginHasher.LoginHash("root", "cipher", Challenge(hashMethod: "md5")).Length);
        Assert.Equal(64, GLiNetLoginHasher.LoginHash("root", "cipher", Challenge(hashMethod: "sha256")).Length);
        Assert.Equal(128, GLiNetLoginHasher.LoginHash("root", "cipher", Challenge(hashMethod: "sha512")).Length);
    }

    [Fact]
    public void RejectsUnsupportedDigestMethod()
    {
        Assert.Throws<RouterRpcException>(() => GLiNetLoginHasher.LoginHash("root", "cipher", Challenge(hashMethod: "sha3")));
    }
}
