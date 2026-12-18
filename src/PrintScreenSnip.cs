// WinRust: bare Print Screen opens the Windows Snipping Tool overlay.
// Default: ordinary user. Optional elevated receiver delegates URI activation to a limited task.
using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Security.Principal;
using System.Windows.Forms;

sealed class PrintScreenSnip : NativeWindow
{
    const int HotkeyId = 1, WM_HOTKEY = 0x0312, WM_CLOSE = 0x0010;
    const uint VK_SNAPSHOT = 0x2C, MOD_NOREPEAT = 0x4000;

    [DllImport("user32.dll", SetLastError = true)]
    static extern bool RegisterHotKey(IntPtr window, int id, uint modifiers, uint key);

    [DllImport("user32.dll")]
    static extern bool UnregisterHotKey(IntPtr window, int id);

    static bool elevated;

    // Do not open a per-user protocol handler from a high-integrity process.
    static void RequestSnip()
    {
        if (!elevated)
        {
            Process.Start(new ProcessStartInfo("ms-screenclip:") { UseShellExecute = true });
            return;
        }
        dynamic service = null, folder = null, task = null, running = null;
        try
        {
            string taskName;
            using (WindowsIdentity user = WindowsIdentity.GetCurrent())
                taskName = "WinRust-PrintScreenSnip-Open-" + user.User.Value;
            service = Activator.CreateInstance(Type.GetTypeFromProgID("Schedule.Service", true));
            service.Connect();
            folder = service.GetFolder(@"\");
            task = folder.GetTask(taskName);
            if (task.Definition.Principal.RunLevel != 0)
                throw new InvalidOperationException("The snipping task must run with standard rights.");
            running = task.Run(null);
        }
        finally
        {
            foreach (object item in new object[] { running, task, folder, service })
                if (item != null && Marshal.IsComObject(item)) Marshal.ReleaseComObject(item);
        }
    }

    [STAThread]
    static int Main(string[] args)
    {
        using (WindowsIdentity user = WindowsIdentity.GetCurrent())
            elevated = new WindowsPrincipal(user).IsInRole(WindowsBuiltInRole.Administrator);
        if (args.Length == 1 && args[0] == "--snip")
        {
            if (elevated) return 5;
            try { RequestSnip(); return 0; }
            catch (System.ComponentModel.Win32Exception error) { return error.NativeErrorCode; }
        }
        if (args.Length != 0) return 87;
        var listener = new PrintScreenSnip();
        // HWND_MESSAGE: no desktop window or taskbar button.
        listener.CreateHandle(new CreateParams { Parent = new IntPtr(-3), Caption = "PrintScreenSnip" });
        if (!RegisterHotKey(listener.Handle, HotkeyId, MOD_NOREPEAT, VK_SNAPSHOT))
            return Marshal.GetLastWin32Error(); // Also prevents duplicate instances.
        try { Application.Run(); }
        finally
        {
            UnregisterHotKey(listener.Handle, HotkeyId);
            listener.DestroyHandle();
        }
        return 0;
    }

    protected override void WndProc(ref Message message)
    {
        if (message.Msg == WM_HOTKEY && message.WParam == new IntPtr(HotkeyId))
        {
            try { RequestSnip(); }
            catch (Exception error) { MessageBox.Show(error.Message, "PrintScreenSnip"); }
            return;
        }
        if (message.Msg == WM_CLOSE) { Application.ExitThread(); return; }
        base.WndProc(ref message);
    }
}
