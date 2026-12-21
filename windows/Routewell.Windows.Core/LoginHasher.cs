using System.Security.Cryptography;
using System.Text;
using CryptSharp;

namespace Routewell.Windows.Core;

/// <summary>Computes the Unix-crypt cipher and digest GL.iNet's login RPC expects.</summary>
public static class GLiNetLoginHasher
{
    public static string PasswordCipher(string password, GLiNetChallenge challenge)
    {
        var salt = SanitizeSalt(challenge.Salt);
        if (salt.Length == 0)
            throw new RouterRpcException(RouterRpcErrorKind.MalformedResponse, "The router sent an empty salt.");
        return challenge.Alg switch
        {
            1 => Crypter.MD5.Crypt(password, $"$1${salt}"),
            5 => Crypter.Sha256.Crypt(password, $"$5${salt}"),
            6 => Crypter.Sha512.Crypt(password, $"$6${salt}"),
            _ => throw new RouterRpcException(
                RouterRpcErrorKind.UnsupportedAlgorithm,
                $"The router asked for an unsupported password algorithm ({challenge.Alg})."),
        };
    }

    public static string LoginHash(string username, string cipher, GLiNetChallenge challenge)
    {
        var material = Encoding.UTF8.GetBytes($"{username}:{cipher}:{challenge.Nonce}");
        byte[] digest;
        switch (challenge.HashMethod)
        {
            case null:
            case "":
            case "md5":
                digest = MD5.HashData(material);
                break;
            case "sha256":
                digest = SHA256.HashData(material);
                break;
            case "sha512":
                digest = SHA512.HashData(material);
                break;
            default:
                throw new RouterRpcException(
                    RouterRpcErrorKind.UnsupportedHashMethod,
                    $"The router asked for an unsupported hash method ({challenge.HashMethod}).");
        }
        return Convert.ToHexString(digest).ToLowerInvariant();
    }

    public static string LoginHashFromPassword(string username, string password, GLiNetChallenge challenge)
        => LoginHash(username, PasswordCipher(password, challenge), challenge);

    private static string SanitizeSalt(string salt)
        => salt.Trim('\r', '\n').Trim('$');
}
