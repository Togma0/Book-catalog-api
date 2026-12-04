using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Text;
using System.Windows.Forms;

internal static class BookShelfLauncher
{
    [STAThread]
    private static int Main()
    {
        string scriptPath = null;
        try
        {
            using (Stream resource = Assembly.GetExecutingAssembly().GetManifestResourceStream("BookShelf.ps1"))
            {
                if (resource == null)
                    throw new InvalidOperationException("Embedded application script was not found.");

                scriptPath = Path.Combine(Path.GetTempPath(), "BookShelf-" + Guid.NewGuid().ToString("N") + ".ps1");
                using (var output = new FileStream(scriptPath, FileMode.CreateNew, FileAccess.Write, FileShare.None))
                {
                    byte[] preamble = Encoding.UTF8.GetPreamble();
                    output.Write(preamble, 0, preamble.Length);
                    resource.CopyTo(output);
                }
            }

            var start = new ProcessStartInfo
            {
                FileName = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), "WindowsPowerShell\\v1.0\\powershell.exe"),
                Arguments = "-NoProfile -STA -ExecutionPolicy Bypass -File \"" + scriptPath + "\"",
                UseShellExecute = false,
                CreateNoWindow = true,
                WindowStyle = ProcessWindowStyle.Hidden
            };

            using (Process app = Process.Start(start))
            {
                if (app == null)
                    throw new InvalidOperationException("Windows PowerShell could not be started.");
                app.WaitForExit();
                return app.ExitCode;
            }
        }
        catch (Exception ex)
        {
            MessageBox.Show("Не удалось запустить BookShelf.\n\n" + ex.Message,
                "BookShelf", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
        finally
        {
            if (!String.IsNullOrEmpty(scriptPath))
            {
                try { File.Delete(scriptPath); } catch { }
            }
        }
    }
}
