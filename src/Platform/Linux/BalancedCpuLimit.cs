using System.Net.Sockets;
using System.Text;
using System.Text.Json;

namespace GHelper.Linux.Platform.Linux;

internal sealed record BalancedCpuLimitStatus(int ConfiguredMhz, int MinMhz, int MaxMhz,
    bool Balanced, int CurrentMinKhz, int CurrentMaxKhz, string? Error);

internal static class BalancedCpuLimit
{
    private const string SocketPath = "/run/ghelper-jammy-cpu/control.sock";

    public static async Task<BalancedCpuLimitStatus?> RequestAsync(int? mhz = null)
    {
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(8));
        using var socket = new Socket(AddressFamily.Unix, SocketType.Stream, ProtocolType.Unspecified);
        try
        {
            await socket.ConnectAsync(new UnixDomainSocketEndPoint(SocketPath), timeout.Token);
            using var stream = new NetworkStream(socket);
            string command = mhz.HasValue ? FormattableString.Invariant($"SET {mhz.Value}\n") : "STATUS\n";
            await stream.WriteAsync(Encoding.ASCII.GetBytes(command), timeout.Token);
            using var reader = new StreamReader(stream, Encoding.UTF8);
            string? reply = await reader.ReadLineAsync(timeout.Token);
            if (reply == null)
                return null;
            using var document = JsonDocument.Parse(reply);
            var result = document.RootElement;
            if (result.TryGetProperty("error", out var error))
                return new(0, 0, 0, false, 0, 0, error.GetString() ?? "Unknown service error");
            return new(result.GetProperty("configuredMhz").GetInt32(), result.GetProperty("minMhz").GetInt32(),
                result.GetProperty("maxMhz").GetInt32(), result.GetProperty("balanced").GetBoolean(),
                result.GetProperty("currentMinKhz").GetInt32(), result.GetProperty("currentMaxKhz").GetInt32(), null);
        }
        catch (Exception error) when (error is SocketException or IOException or JsonException or OperationCanceledException
                                      or KeyNotFoundException or InvalidOperationException or FormatException)
        {
            if (mhz.HasValue)
                Helpers.Logger.WriteLine("Balanced CPU ceiling request failed", error);
            return null;
        }
    }
}
