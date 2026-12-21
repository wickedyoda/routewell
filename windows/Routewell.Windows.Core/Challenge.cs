using System.Text.Json;

namespace Routewell.Windows.Core;

/// <summary>The challenge GL.iNet returns before login: algorithm, salt, nonce, hash method.</summary>
public sealed record GLiNetChallenge(int Alg, string Salt, string Nonce, string? HashMethod)
{
    public static GLiNetChallenge FromResult(JsonElement result)
    {
        if (!result.TryGetProperty("alg", out var algElement))
            throw new RouterRpcException(RouterRpcErrorKind.MalformedResponse, "The router did not send a login challenge.");
        var alg = ReadInt(algElement);
        if (alg is null)
            throw new RouterRpcException(RouterRpcErrorKind.MalformedResponse, "The router sent an invalid login challenge.");
        if (!result.TryGetProperty("salt", out var saltElement) || saltElement.ValueKind != JsonValueKind.String)
            throw new RouterRpcException(RouterRpcErrorKind.MalformedResponse, "The router did not send a login salt.");
        if (!result.TryGetProperty("nonce", out var nonceElement) || nonceElement.ValueKind != JsonValueKind.String)
            throw new RouterRpcException(RouterRpcErrorKind.MalformedResponse, "The router did not send a login nonce.");
        var hashMethod = result.TryGetProperty("hash-method", out var hashElement) && hashElement.ValueKind == JsonValueKind.String
            ? hashElement.GetString()
            : null;
        return new GLiNetChallenge(alg.Value, saltElement.GetString()!, nonceElement.GetString()!, hashMethod);
    }

    private static int? ReadInt(JsonElement element) => element.ValueKind switch
    {
        JsonValueKind.Number when element.TryGetInt32(out var value) => value,
        JsonValueKind.String when int.TryParse(element.GetString(), out var value) => value,
        _ => null,
    };
}
