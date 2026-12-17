// WinRust: bare Print Screen opens the Windows Snipping Tool overlay.
// Build with .NET Framework csc /target:winexe /r:System.Windows.Forms.dll PrintScreenSnip.cs
using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Windows.Forms;

sealed class PrintScreenSnip : NativeWindow
{
    const int HotkeyId = 1, WM_HOTKEY = 0x0312, WM_CLOSE = 0x0010;
    const uint VK_SNAPSHOT = 0x2C, MOD_NOREPEAT = 0x4000;

    [DllImport("user32.dll", SetLastError = true)]
    static extern bool RegisterHotKey(IntPtr window, int id, uint modifiers, uint key);

    [DllImport("user32.dll")]
    static extern bool UnregisterHotKey(IntPtr window, int id);

    [STAThread]
    static int Main()
    {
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
            try { Process.Start(new ProcessStartInfo("ms-screenclip:") { UseShellExecute = true }); }
            catch (System.ComponentModel.Win32Exception error) { MessageBox.Show(error.Message, "PrintScreenSnip"); }
            return;
        }
        if (message.Msg == WM_CLOSE) { Application.ExitThread(); return; }
        base.WndProc(ref message);
    }
}
