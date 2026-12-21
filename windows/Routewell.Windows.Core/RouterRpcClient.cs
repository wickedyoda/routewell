using System.Net.Security;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;

namespace Routewell.Windows.Core;

public enum RouterRpcErrorKind
{
    Transport,
    HttpStatus,
    MalformedResponse,
    AccessDenied,
    LoginPaused,
    MethodNotFound,
    InvalidParameters,
    RpcError,
    UnsupportedAlgorithm,
    UnsupportedHashMethod,
    CredentialUnavailable,
}

public sealed class RouterRpcException : Exception
{
    public RouterRpcErrorKind Kind { get; }
    public int? Code { get; }

    public RouterRpcException(RouterRpcErrorKind kind, string message, int? code = null, Exception? inner = null)
        : base(message, inner)
    {
        Kind = kind;
        Code = code;
    }
}

public sealed class CertificatePrompt
{
    public required RouterEndpoint Endpoint { get; init; }
    public required string Fingerprint { get; init; }
    public required TrustDecision Decision { get; init; }
    public string? StoredFingerprint { get; init; }
}

public static class RouterHttpClientFactory
{
    public static string Fingerprint(X509Certificate2 certificate)
        => Convert.ToHexString(SHA256.HashData(certificate.RawData));

    public static HttpClient Create(
        RouterEndpoint endpoint,
        TrustStore store,
        Func<CertificatePrompt, bool> prompt)
    {
        var handler = new HttpClientHandler
        {
            AllowAutoRedirect = false,
            UseCookies = false,
            AutomaticDecompression = System.Net.DecompressionMethods.GZip | System.Net.DecompressionMethods.Deflate,
        };
        handler.ServerCertificateCustomValidationCallback = (_, certificate, _, errors) =>
        {
            if (certificate is null) return false;
            var fingerprint = Fingerprint(certificate);
            var stored = store.Find(endpoint);
            var decision = TrustEvaluator.Decide(errors == SslPolicyErrors.None, fingerprint, stored);
            if (decision == TrustDecision.Trusted) return true;
            var accepted = prompt(new CertificatePrompt
            {
                Endpoint = endpoint,
                Fingerprint = fingerprint,
                Decision = decision,
                StoredFingerprint = stored?.Fingerprint,
            });
            if (accepted) store.Save(endpoint, fingerprint);
            return accepted;
        };
        return new HttpClient(handler) { Timeout = TimeSpan.FromSeconds(20) };
    }
}

/// <summary>GL.iNet JSON-RPC client: two-challenge login, authenticated calls, logout.</summary>
public sealed class RouterRpcClient : IDisposable
{
    private readonly RouterEndpoint _endpoint;
    private readonly string _username;
    private readonly Func<CancellationToken, Task<string>> _passwordProvider;
    private readonly HttpClient _httpClient;
    private readonly Action<string>? _log;
    private readonly SemaphoreSlim _loginGate = new(1, 1);
    private string? _sid;
    private int _requestCounter;

    public RouterRpcClient(
        RouterEndpoint endpoint,
        string username,
        Func<CancellationToken, Task<string>> passwordProvider,
        HttpClient httpClient,
        Action<string>? log = null)
    {
        _endpoint = endpoint;
        _username = username;
        _passwordProvider = passwordProvider;
        _httpClient = httpClient;
        _log = log;
    }

    public string Username => _username;

    public async Task<string> SessionIdAsync(CancellationToken cancellationToken = default)
    {
        if (_sid is not null) return _sid;
        await _loginGate.WaitAsync(cancellationToken).ConfigureAwait(false);
        try
        {
            return _sid ??= await PerformLoginAsync(cancellationToken).ConfigureAwait(false);
        }
        finally
        {
            _loginGate.Release();
        }
    }

    public async Task<System.Text.Json.JsonElement> CallAsync(
        string objectName,
        string methodName,
        object? parameters = null,
        CancellationToken cancellationToken = default)
    {
        var sid = await SessionIdAsync(cancellationToken).ConfigureAwait(false);
        try
        {
            return await PerformCallAsync(objectName, methodName, parameters, sid, cancellationToken).ConfigureAwait(false);
        }
        catch (RouterRpcException ex) when (ex.Kind == RouterRpcErrorKind.AccessDenied)
        {
            _sid = null;
            var secondSid = await SessionIdAsync(cancellationToken).ConfigureAwait(false);
            return await PerformCallAsync(objectName, methodName, parameters, secondSid, cancellationToken).ConfigureAwait(false);
        }
    }

    public async Task LogoutAsync(CancellationToken cancellationToken = default)
    {
        var sid = _sid;
        if (sid is null) return;
        _sid = null;
        try
        {
            await PerformRpcAsync(
                "logout",
                new Dictionary<string, object?> { ["sid"] = sid },
                cookie: sid,
                methodContext: "logout",
                cancellationToken: cancellationToken).ConfigureAwait(false);
        }
        catch (Exception)
        {
            // Best effort: a failed logout must not hide the original result.
        }
    }

    private async Task<string> PerformLoginAsync(CancellationToken cancellationToken)
    {
        var first = GLiNetChallenge.FromResult(
            await PerformRpcAsync(
                "challenge",
                new Dictionary<string, object?> { ["username"] = _username },
                cookie: null,
                methodContext: "challenge",
                cancellationToken: cancellationToken).ConfigureAwait(false));

        string password;
        try
        {
            password = await _passwordProvider(cancellationToken).ConfigureAwait(false);
        }
        catch (OperationCanceledException)
        {
            throw;
        }
        catch (Exception ex)
        {
            throw new RouterRpcException(RouterRpcErrorKind.CredentialUnavailable, "The router password is unavailable.", inner: ex);
        }

        var cipher = GLiNetLoginHasher.PasswordCipher(password, first);
        var fresh = GLiNetChallenge.FromResult(
            await PerformRpcAsync(
                "challenge",
                new Dictionary<string, object?> { ["username"] = _username },
                cookie: null,
                methodContext: "challenge",
                cancellationToken: cancellationToken).ConfigureAwait(false));
        if (fresh.Alg != first.Alg || fresh.Salt != first.Salt)
            cipher = GLiNetLoginHasher.PasswordCipher(password, fresh);
        var hash = GLiNetLoginHasher.LoginHash(_username, cipher, fresh);
        var result = await PerformRpcAsync(
            "login",
            new Dictionary<string, object?> { ["username"] = _username, ["hash"] = hash },
            cookie: null,
            methodContext: "login",
            cancellationToken: cancellationToken).ConfigureAwait(false);
        if (!result.TryGetProperty("sid", out var sidElement) || sidElement.ValueKind != System.Text.Json.JsonValueKind.String)
            throw new RouterRpcException(RouterRpcErrorKind.MalformedResponse, "The router did not return a session.");
        _log?.Invoke("Signed in to the router.");
        return sidElement.GetString()!;
    }

    private Task<System.Text.Json.JsonElement> PerformCallAsync(
        string objectName,
        string methodName,
        object? parameters,
        string sid,
        CancellationToken cancellationToken)
    {
        var context = $"{objectName}.{methodName}";
        var args = new object?[]
        {
            sid,
            objectName,
            methodName,
            parameters ?? new Dictionary<string, object?>(),
        };
        return PerformRpcAsync("call", args, cookie: sid, methodContext: context, cancellationToken: cancellationToken);
    }

    private async Task<System.Text.Json.JsonElement> PerformRpcAsync(
        string method,
        object paramsValue,
        string? cookie,
        string? methodContext,
        CancellationToken cancellationToken)
    {
        var id = Interlocked.Increment(ref _requestCounter);
        var body = System.Text.Json.JsonSerializer.Serialize(new Dictionary<string, object?>
        {
            ["jsonrpc"] = "2.0",
            ["id"] = id,
            ["method"] = method,
            ["params"] = paramsValue,
        });
        using var request = new HttpRequestMessage(HttpMethod.Post, _endpoint.RpcUri)
        {
            Content = new StringContent(body, System.Text.Encoding.UTF8, "application/json"),
        };
        if (cookie is not null)
            request.Headers.TryAddWithoutValidation("Cookie", $"Admin-Token={cookie}");

        System.Net.Http.HttpResponseMessage response;
        string responseText;
        try
        {
            response = await _httpClient.SendAsync(request, cancellationToken).ConfigureAwait(false);
            responseText = await response.Content.ReadAsStringAsync(cancellationToken).ConfigureAwait(false);
        }
        catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
        {
            throw;
        }
        catch (OperationCanceledException ex)
        {
            throw new RouterRpcException(RouterRpcErrorKind.Transport, "The router did not respond in time.", inner: ex);
        }
        catch (HttpRequestException ex)
        {
            throw new RouterRpcException(RouterRpcErrorKind.Transport, "Could not connect to the router.", inner: ex);
        }

        using (response)
        {
            if ((int)response.StatusCode != 200)
                throw new RouterRpcException(RouterRpcErrorKind.HttpStatus, $"The router returned HTTP {(int)response.StatusCode}.");

            System.Text.Json.JsonDocument document;
            try
            {
                document = System.Text.Json.JsonDocument.Parse(responseText);
            }
            catch (System.Text.Json.JsonException ex)
            {
                throw new RouterRpcException(RouterRpcErrorKind.MalformedResponse, "The router returned invalid JSON.", inner: ex);
            }

            using (document)
            {
                var root = document.RootElement;
                if (root.ValueKind != System.Text.Json.JsonValueKind.Object ||
                    !root.TryGetProperty("jsonrpc", out _))
                    throw new RouterRpcException(RouterRpcErrorKind.MalformedResponse, "The router returned an unexpected response.");

                if (root.TryGetProperty("error", out var error))
                    throw MapError(error, methodContext);
                if (root.TryGetProperty("result", out var result))
                {
                    _log?.Invoke($"RPC {methodContext ?? method} ok.");
                    return result.Clone();
                }
                throw new RouterRpcException(RouterRpcErrorKind.MalformedResponse, "The router returned an empty response.");
            }
        }
    }

    private static RouterRpcException MapError(System.Text.Json.JsonElement error, string? methodContext)
    {
        if (error.ValueKind != System.Text.Json.JsonValueKind.Object ||
            !error.TryGetProperty("code", out var codeElement) ||
            !codeElement.TryGetInt32(out var code))
            return new RouterRpcException(RouterRpcErrorKind.MalformedResponse, "The router returned an invalid error.");

        var message = error.TryGetProperty("message", out var messageElement) &&
                      messageElement.ValueKind == System.Text.Json.JsonValueKind.String
            ? (messageElement.GetString() ?? string.Empty)
            : string.Empty;
        if (message.Length > 120) message = message[..120];

        return code switch
        {
            -32000 => new RouterRpcException(RouterRpcErrorKind.AccessDenied, "Access denied.", code),
            -32003 => new RouterRpcException(RouterRpcErrorKind.LoginPaused, "Login is paused by the router.", code),
            -32601 => new RouterRpcException(
                RouterRpcErrorKind.MethodNotFound,
                $"The router does not support {methodContext ?? "this request"}.",
                code),
            -32602 => new RouterRpcException(RouterRpcErrorKind.InvalidParameters, "The router rejected the request parameters.", code),
            _ => new RouterRpcException(RouterRpcErrorKind.RpcError, message.Length > 0 ? message : $"Router error {code}.", code),
        };
    }

    public void Dispose()
    {
        _httpClient.Dispose();
        _loginGate.Dispose();
    }
}
