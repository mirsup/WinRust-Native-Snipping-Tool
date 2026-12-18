// Single-purpose installer for the WinRust startup mod. Built with an embedded EXE.
// No network, shell commands, passwords or user-supplied executable paths.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Security.AccessControl;
using System.Security.Cryptography;
using System.Security.Principal;
using System.Windows.Forms;

[assembly: AssemblyTitle("WinRust Native Snipping Tool Setup")]
[assembly: AssemblyDescription("Install the Print Screen listener for the current user")]
[assembly: AssemblyCompany("mirsup")]

internal static class HotkeySetup
{
    const string App = "PrintScreenSnip";
    const string Title = "WinRust Native Snipping Tool";
    static readonly string Sid = WindowsIdentity.GetCurrent().User.Value;
    static readonly string Name = "WinRust-" + App + "-" + Sid;
    static readonly string Dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), Name);
    static readonly string Exe = Path.Combine(Dir, App + ".exe");
    static readonly string[] Tasks = {
        "WinRust-PrintScreenSnip-Open-" + Sid,
        Name
    };

    static string Hash(Stream stream)
    {
        using (SHA256 sha = SHA256.Create())
            return BitConverter.ToString(sha.ComputeHash(stream)).Replace("-", "").ToLowerInvariant();
    }

    static void CreateTask(dynamic scheduler, dynamic folder, string taskName)
    {
        bool listener = taskName == Name;
        dynamic def = scheduler.NewTask(0);
        def.RegistrationInfo.Description = listener ? Title + ": start Print Screen listener on request from WinRust" : "Open the Windows snipping toolbar as a standard user";
        def.Principal.UserId = Sid;
        def.Principal.LogonType = 3; // TASK_LOGON_INTERACTIVE_TOKEN
        def.Principal.RunLevel = listener ? 1 : 0;
        def.Settings.MultipleInstances = 2;
        def.Settings.DisallowStartIfOnBatteries = false;
        def.Settings.StopIfGoingOnBatteries = false;
        def.Settings.AllowDemandStart = true;
        def.Settings.ExecutionTimeLimit = listener ? "PT0S" : "PT1M";
        def.Settings.Priority = 4;
        dynamic action = def.Actions.Create(0);
        action.Path = Exe;
        action.WorkingDirectory = Dir;
        if (!listener) action.Arguments = "--snip";
        // No logon trigger. Removing the .txt stops future starts. Create only;
        // the signed-in account can read/run but cannot edit the task unelevated.
        string acl = "O:BAG:BAD:P(A;;GA;;;SY)(A;;GA;;;BA)(A;;GRGX;;;" + Sid + ")";
        folder.RegisterTaskDefinition(taskName, def, 18, Sid, null, 3, acl);
    }

    static void Install(dynamic scheduler, dynamic folder)
    {
        foreach (Process p in Process.GetProcessesByName(App))
            using (p) if (p.SessionId == Process.GetCurrentProcess().SessionId)
                throw new InvalidOperationException("Close the other copy of " + App + " before installing.");
        if (Directory.Exists(Dir) || File.Exists(Dir))
            throw new IOException("A previous installation exists. Remove it before reinstalling: " + Dir);
        var acl = new DirectorySecurity();
        acl.SetSecurityDescriptorSddlForm("O:BAG:BAD:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)(A;OICI;0x1200a9;;;BU)");
        var created = new Stack<string>();
        bool copied = false;
        Directory.CreateDirectory(Dir, acl);
        try
        {
            if ((File.GetAttributes(Dir) & FileAttributes.ReparsePoint) != 0 || !Directory.GetAccessControl(Dir).AreAccessRulesProtected)
                throw new IOException("Not a protected program directory.");
            using (Stream src = Assembly.GetExecutingAssembly().GetManifestResourceStream("helper.exe"))
            using (var dst = new FileStream(Exe, FileMode.CreateNew, FileAccess.ReadWrite, FileShare.None))
            {
                copied = true;
                src.CopyTo(dst);
                src.Position = dst.Position = 0;
                if (Hash(src) != Hash(dst)) throw new IOException("Installed file failed SHA-256 verification.");
            }
            foreach (string task in Tasks)
            {
                CreateTask(scheduler, folder, task);
                created.Push(task);
            }
        }
        catch
        {
            foreach (string task in created) folder.DeleteTask(task, 0);
            if (copied) File.Delete(Exe);
            if (Directory.GetFileSystemEntries(Dir).Length == 0) Directory.Delete(Dir);
            throw;
        }
    }

    static void Remove(dynamic folder)
    {
        if ((File.GetAttributes(Dir) & FileAttributes.ReparsePoint) != 0) throw new IOException("Unexpected link.");
        foreach (string name in Tasks)
        {
            dynamic def = folder.GetTask(name).Definition;
            if (def.Actions.Count != 1 || def.Triggers.Count != 0 ||
                !String.Equals((string)def.Actions.Item(1).Path, Exe, StringComparison.OrdinalIgnoreCase) ||
                ((string)def.Actions.Item(1).Arguments ?? "") != (name == Name ? "" : "--snip") ||
                (int)def.Principal.RunLevel != (name == Name ? 1 : 0))
                throw new InvalidOperationException("Unrecognized task; not removing: " + name);
        }
        for (int i = Tasks.Length - 1; i >= 0; --i)
        {
            dynamic task = folder.GetTask(Tasks[i]);
            task.Enabled = false;
            if ((int)task.State == 4) task.Stop(0);
            folder.DeleteTask(Tasks[i], 0);
        }
        for (int retry = 0; ; ++retry)
        {
            try { File.Delete(Exe); break; }
            catch (IOException) { if (retry >= 20) throw; System.Threading.Thread.Sleep(150); }
        }
        if (Directory.GetFileSystemEntries(Dir).Length == 0) Directory.Delete(Dir);
    }

    [STAThread]
    static int Main(string[] args)
    {
        try
        {
            if (args.Length == 2 && args[0] == "--check")
            {
                using (Stream src = Assembly.GetExecutingAssembly().GetManifestResourceStream("helper.exe"))
                    return String.Equals(Hash(src), args[1], StringComparison.OrdinalIgnoreCase) ? 0 : 1;
            }
            bool remove = args.Length == 0 || (args.Length == 1 && args[0] == "--remove");
            if (!remove && (args.Length != 2 || args[0] != "--install" || args[1] != Sid))
                throw new InvalidOperationException("Use the same account for the Windows UAC prompt.");
            if (!new WindowsPrincipal(WindowsIdentity.GetCurrent()).IsInRole(WindowsBuiltInRole.Administrator))
                throw new InvalidOperationException("Run this setup as administrator. Start installation from the WinRust mod.");
            dynamic scheduler = Activator.CreateInstance(Type.GetTypeFromProgID("Schedule.Service", true));
            scheduler.Connect();
            dynamic folder = scheduler.GetFolder(@"\");
            if (remove)
            {
                if (MessageBox.Show("Remove the installed helper and its tasks? Remove the WinRust mod too to stop future prompts.", Title, MessageBoxButtons.YesNo, MessageBoxIcon.Question, MessageBoxDefaultButton.Button2) != DialogResult.Yes) return 2;
                Remove(folder);
            }
            else Install(scheduler, folder);
            return 0;
        }
        catch (Exception ex) { MessageBox.Show(ex.Message, Title, MessageBoxButtons.OK, MessageBoxIcon.Error); return 1; }
    }
}
