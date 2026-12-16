using System.Diagnostics;
using System.Reflection;
using System.Security.Cryptography;
using Microsoft.Win32;
using System.Windows.Forms;

namespace VoodooComboLauncher;

internal static class Program
{
    [STAThread]
    private static void Main()
    {
        ApplicationConfiguration.Initialize();
        RegisterInviteProtocol();
        var roomCode = ReadInviteCode();
        var installedGame = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "VoodooCombo", "Game", "VoodooCombo-game.exe");
        if (Process.GetProcessesByName("VoodooCombo-game").Any(process =>
        {
            try { return string.Equals(process.MainModule?.FileName, installedGame, StringComparison.OrdinalIgnoreCase); }
            catch { return false; }
        }))
        {
            MessageBox.Show("VoodooCombo ya está abierto.", "VoodooCombo", MessageBoxButtons.OK, MessageBoxIcon.Information);
            return;
        }

        using var window = new SetupWindow(roomCode);
        Application.Run(window);
    }

    private static void RegisterInviteProtocol()
    {
        try
        {
            var launcherPath = Environment.ProcessPath;
            if (string.IsNullOrWhiteSpace(launcherPath)) return;
            using var protocol = Registry.CurrentUser.CreateSubKey(@"Software\Classes\voodoocombo");
            protocol?.SetValue("", "URL:VoodooCombo room invitation");
            protocol?.SetValue("URL Protocol", "");
            using var icon = protocol?.CreateSubKey("DefaultIcon");
            icon?.SetValue("", $"\"{launcherPath}\",0");
            using var command = protocol?.CreateSubKey(@"shell\open\command");
            command?.SetValue("", $"\"{launcherPath}\" \"%1\"");
        }
        catch
        {
            // Copiar el código sigue disponible aunque Windows no permita registrar el enlace.
        }
    }

    private static string ReadInviteCode()
    {
        var invite = Environment.GetCommandLineArgs().Skip(1)
            .Select(argument => Uri.TryCreate(argument, UriKind.Absolute, out var uri) ? uri : null)
            .FirstOrDefault(uri => uri?.Scheme.Equals("voodoocombo", StringComparison.OrdinalIgnoreCase) == true && uri.Host.Equals("join", StringComparison.OrdinalIgnoreCase));
        var code = invite?.AbsolutePath.Trim('/').ToUpperInvariant() ?? "";
        return code.Length == 5 && code.All(character => "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".Contains(character)) ? code : "";
    }
}

internal sealed class SetupWindow : Form
{
    private readonly Label _message = new() { AutoSize = false, Left = 24, Top = 24, Width = 390, Height = 42, Text = "Preparando VoodooCombo…" };
    private readonly ProgressBar _progress = new() { Left = 24, Top = 78, Width = 390, Height = 18, Minimum = 0, Maximum = 100 };
    private readonly string _roomCode;
    private bool _started;

    public SetupWindow(string roomCode)
    {
        _roomCode = roomCode;
        Text = "VoodooCombo";
        Width = 454;
        Height = 158;
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        MinimizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        Controls.Add(_message);
        Controls.Add(_progress);
        Shown += async (_, _) => await PrepareAndLaunchAsync();
    }

    private async Task PrepareAndLaunchAsync()
    {
        if (_started) return;
        _started = true;
        try
        {
            var installDirectory = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "VoodooCombo", "Game");
            Directory.CreateDirectory(installDirectory);
            var payloads = new[]
            {
                (Resource: "Payload.Game.exe", File: "VoodooCombo-game.exe", Label: "Preparando el juego…"),
                (Resource: "Payload.Fusion.dll", File: "libfusion.windows.template_release.x86_64.release.dll", Label: "Preparando componentes…")
            };
            long totalBytes = payloads.Sum(item => GetResourceLength(item.Resource));
            long completedBytes = 0;

            foreach (var payload in payloads)
            {
                _message.Text = payload.Label;
                using var resource = GetResource(payload.Resource);
                var destination = Path.Combine(installDirectory, payload.File);
                var shouldWrite = !File.Exists(destination) || !await HasSameHashAsync(resource, destination);
                resource.Position = 0;
                if (shouldWrite)
                    completedBytes += await WriteResourceAsync(resource, destination + ".new", completedBytes, totalBytes);
                else
                    completedBytes += resource.Length;
                if (shouldWrite)
                {
                    var staged = destination + ".new";
                    File.Move(staged, destination, true);
                }
                SetProgress(completedBytes, totalBytes);
            }

            _message.Text = "Iniciando VoodooCombo…";
            var startInfo = new ProcessStartInfo(Path.Combine(installDirectory, "VoodooCombo-game.exe"))
            {
                WorkingDirectory = installDirectory,
                UseShellExecute = true
            };
            if (!string.IsNullOrEmpty(_roomCode))
            {
                startInfo.ArgumentList.Add("--");
                startInfo.ArgumentList.Add("--room-code");
                startInfo.ArgumentList.Add(_roomCode);
            }
            Process.Start(startInfo);
            Close();
        }
        catch (Exception error)
        {
            MessageBox.Show($"No se pudo iniciar VoodooCombo.\n\n{error.Message}", "VoodooCombo", MessageBoxButtons.OK, MessageBoxIcon.Error);
            Close();
        }
    }

    private static Stream GetResource(string name) =>
        Assembly.GetExecutingAssembly().GetManifestResourceStream(name)
        ?? throw new FileNotFoundException($"No se encontró el componente integrado: {name}");

    private static long GetResourceLength(string name)
    {
        using var resource = GetResource(name);
        return resource.Length;
    }

    private static async Task<bool> HasSameHashAsync(Stream resource, string path)
    {
        resource.Position = 0;
        await using var existing = File.OpenRead(path);
        var existingHash = await SHA256.HashDataAsync(existing);
        var embeddedHash = await SHA256.HashDataAsync(resource);
        return CryptographicOperations.FixedTimeEquals(existingHash, embeddedHash);
    }

    private async Task<long> WriteResourceAsync(Stream resource, string path, long completedBytes, long totalBytes)
    {
        resource.Position = 0;
        await using var output = new FileStream(path, FileMode.Create, FileAccess.Write, FileShare.None, 1024 * 1024, true);
        var buffer = new byte[1024 * 1024];
        long written = 0;
        int read;
        while ((read = await resource.ReadAsync(buffer)) > 0)
        {
            await output.WriteAsync(buffer.AsMemory(0, read));
            completedBytes += read;
            written += read;
            SetProgress(completedBytes, totalBytes);
            await Task.Yield();
        }
        return written;
    }

    private void SetProgress(long completed, long total)
    {
        var value = (int)Math.Clamp(100d * completed / Math.Max(1L, total), 0d, 100d);
        if (InvokeRequired) BeginInvoke(() => _progress.Value = value);
        else _progress.Value = value;
    }
}
