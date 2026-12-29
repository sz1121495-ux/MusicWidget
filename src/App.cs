using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using System.Drawing;
using Microsoft.Win32;

[assembly: AssemblyTitle("MusicWidget")]
[assembly: AssemblyProduct("MusicWidget")]
[assembly: AssemblyFileVersion("1.6.0.0")]
[assembly: AssemblyInformationalVersion("beta 1.6")]

static class App {
    delegate bool EnumProc(IntPtr w, IntPtr l);
    [StructLayout(LayoutKind.Sequential)] struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)] struct MONITORINFO { public int Size; public RECT Monitor, Work; public int Flags; }
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc p, IntPtr l);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr w);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr w);
    [DllImport("user32.dll")] static extern bool IsZoomed(IntPtr w);
    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr w, int i);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr w, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr w, out RECT r);
    [DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr w, int flags);
    [DllImport("user32.dll")] static extern bool GetMonitorInfo(IntPtr m, ref MONITORINFO i);
    [DllImport("user32.dll")] static extern IntPtr GetShellWindow();
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
        [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr w, int attr, out int value, int size);

    static bool found;
    static bool Check(IntPtr w, IntPtr l) {
        if (!IsWindowVisible(w) || IsIconic(w)) return true;
        // tool, click-through and no-activate windows are overlays
        if ((GetWindowLong(w, -20) & (0x80 | 0x20 | 0x08000000)) != 0) return true;
        int cloaked;
        if (DwmGetWindowAttribute(w, 14, out cloaked, 4) == 0 && cloaked != 0) return true;
        var cls = new StringBuilder(64);
        GetClassName(w, cls, 64);
        if (cls.ToString() == "Progman" || cls.ToString() == "WorkerW") return true;
        var mi = new MONITORINFO();
        mi.Size = Marshal.SizeOf(typeof(MONITORINFO));
        GetMonitorInfo(MonitorFromWindow(w, 2), ref mi);
        if ((mi.Flags & 1) == 0) return true;
        RECT r;
        GetWindowRect(w, out r);
        if (IsZoomed(w) || (r.Left <= mi.Monitor.Left && r.Top <= mi.Monitor.Top &&
            r.Right >= mi.Monitor.Right && r.Bottom >= mi.Monitor.Bottom)) { found = true; return false; }
        return true;
    }

    [STAThread]
    static void Main(string[] args) {
        try {
            SetProcessDPIAware();
            if (args.Length == 2 && args[0] == "--widget") Widget(int.Parse(args[1]));
            else if (args.Length == 1 && args[0] == "--uninstall") Uninstall(true);
            else if (args.Length == 1 && args[0] == "--uninstall-now") Uninstall(false);
            else if (string.Equals(Assembly.GetExecutingAssembly().Location, Target, StringComparison.OrdinalIgnoreCase)) Watch();
            else Setup();
        } catch (Exception e) {
            while (e.InnerException != null) e = e.InnerException;
            MessageBox.Show("Ошибка:\n" + e.Message, "MusicWidget", MessageBoxButtons.OK, MessageBoxIcon.Error);
            Environment.Exit(1);
        }
    }

    static string Dir { get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "MusicWidget"); } }
    static string Target { get { return Path.Combine(Dir, "MusicWidget.exe"); } }
    static string Link(Environment.SpecialFolder folder) { return Path.Combine(Environment.GetFolderPath(folder), "MusicWidget.lnk"); }
    const string RunKey = @"Software\Microsoft\Windows\CurrentVersion\Run";
    const string RemoveKey = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\MusicWidget";

    static void StopRunning() {
        foreach (var p in Process.GetProcessesByName("MusicWidget"))
            if (p.Id != Process.GetCurrentProcess().Id) {
                try { p.Kill(); p.WaitForExit(3000); }
                catch (InvalidOperationException) { }
                catch (System.ComponentModel.Win32Exception) { }
            }
    }

    static void Shortcut(string path) {
        var type = Type.GetTypeFromProgID("WScript.Shell");
        object shell = Activator.CreateInstance(type);
        object link = type.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[] { path });
        link.GetType().InvokeMember("TargetPath", BindingFlags.SetProperty, null, link, new object[] { Target });
        link.GetType().InvokeMember("Save", BindingFlags.InvokeMethod, null, link, null);
    }

    static void Install(bool desktop, bool autostart) {
        StopRunning();
        Directory.CreateDirectory(Dir);
        File.Copy(Assembly.GetExecutingAssembly().Location, Target, true);
        Shortcut(Link(Environment.SpecialFolder.Programs));
        if (desktop) Shortcut(Link(Environment.SpecialFolder.DesktopDirectory));
        else File.Delete(Link(Environment.SpecialFolder.DesktopDirectory));
        using (var key = Registry.CurrentUser.CreateSubKey(RunKey)) {
            if (autostart) key.SetValue("MusicWidget", "\"" + Target + "\"");
            else key.DeleteValue("MusicWidget", false);
        }
        using (var key = Registry.CurrentUser.CreateSubKey(RemoveKey)) {
            key.SetValue("DisplayName", "MusicWidget");
            key.SetValue("DisplayVersion", "beta 1.6");
            key.SetValue("DisplayIcon", Target);
            key.SetValue("UninstallString", "\"" + Target + "\" --uninstall");
            key.SetValue("NoModify", 1);
            key.SetValue("NoRepair", 1);
        }
        Process.Start(Target);
    }

    static void Uninstall(bool ask) {
        if (ask && MessageBox.Show("Удалить MusicWidget?", "MusicWidget", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return;
        StopRunning();
        var settings = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "MusicWidget");
        if (Directory.Exists(settings)) Directory.Delete(settings, true);
        File.Delete(Link(Environment.SpecialFolder.Programs));
        File.Delete(Link(Environment.SpecialFolder.DesktopDirectory));
        using (var key = Registry.CurrentUser.CreateSubKey(RunKey)) key.DeleteValue("MusicWidget", false);
        Registry.CurrentUser.DeleteSubKeyTree(RemoveKey, false);
        // the running exe cannot delete itself: cmd does it a moment after we exit
        var info = new ProcessStartInfo("cmd.exe", "/c ping 127.0.0.1 -n 3 >nul & del \"" + Target + "\" & rmdir \"" + Dir + "\"");
        info.CreateNoWindow = true;
        info.UseShellExecute = false;
        info.WorkingDirectory = Path.GetTempPath();
        Process.Start(info);
    }

    static void Setup() {
        Application.EnableVisualStyles();
        var form = new Form { Text = "Установка MusicWidget", ClientSize = new Size(420, 250), FormBorderStyle = FormBorderStyle.FixedDialog,
            MaximizeBox = false, StartPosition = FormStartPosition.CenterScreen, Font = new Font("Segoe UI", 10), AutoScaleMode = AutoScaleMode.Dpi,
            Icon = Icon.ExtractAssociatedIcon(Assembly.GetExecutingAssembly().Location) };
        form.AutoScaleDimensions = new SizeF(96, 96);
        var title = new Label { Text = "MusicWidget beta 1.6", Font = new Font("Segoe UI", 16, FontStyle.Bold), Location = new Point(24, 20), AutoSize = true };
        var about = new Label { Text = "Виджет музыки для рабочего стола.", Location = new Point(26, 62), AutoSize = true };
        var desktop = new CheckBox { Text = "Создать ярлык на рабочем столе", Checked = true, Location = new Point(28, 102), AutoSize = true };
        var auto = new CheckBox { Text = "Запускать вместе с Windows", Checked = true, Location = new Point(28, 134), AutoSize = true };
        var ok = new Button { Text = "Установить", Location = new Point(186, 196), Size = new Size(108, 34) };
        var cancel = new Button { Text = "Отмена", Location = new Point(302, 196), Size = new Size(96, 34), DialogResult = DialogResult.Cancel };
        ok.Click += (o, e) => {
            ok.Enabled = false;
            try { Install(desktop.Checked, auto.Checked); form.Close(); }
            catch (Exception x) { ok.Enabled = true; MessageBox.Show("Не удалось установить:\n" + x.Message, "MusicWidget"); }
        };
        form.Controls.AddRange(new Control[] { title, about, desktop, auto, ok, cancel });
        form.AcceptButton = ok;
        form.CancelButton = cancel;
        Application.Run(form);
    }

    static void Watch() {
        bool first;
        var mutex = new Mutex(true, "MusicWidgetSingle", out first);
        if (!first) return;
        string exe = Assembly.GetExecutingAssembly().Location;
        string me = Process.GetCurrentProcess().Id.ToString();
        Process child = null;
        int clear = 2;
        while (true) {
            found = false;
            EnumWindows(Check, IntPtr.Zero);
            clear = found ? 0 : Math.Min(clear + 1, 2);
            if (child != null && child.HasExited) break;
            if (child != null && found) {
                child.Kill();
                child.WaitForExit(3000);
                child = null;
            } else if (child == null && clear >= 2 && GetShellWindow() != IntPtr.Zero) {
                var info = new ProcessStartInfo(exe, "--widget " + me);
                info.UseShellExecute = false;
                child = Process.Start(info);
            }
            Thread.Sleep(200);
        }
        GC.KeepAlive(mutex);
    }

    static void Widget(int parentId) {
        var parent = Process.GetProcessById(parentId);
        var guard = new Thread(() => { parent.WaitForExit(); Environment.Exit(0); });
        guard.IsBackground = true;
        guard.Start();

        Environment.SetEnvironmentVariable("PSExecutionPolicyPreference", "Bypass");
        string script;
        using (var reader = new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream("s"), Encoding.UTF8))
            script = reader.ReadToEnd();

        var sma = Assembly.Load("System.Management.Automation, Version=3.0.0.0, Culture=neutral, PublicKeyToken=31bf3856ad364e35");
        var runspaceType = sma.GetType("System.Management.Automation.Runspaces.Runspace");
        var factory = sma.GetType("System.Management.Automation.Runspaces.RunspaceFactory");
        object runspace = factory.GetMethod("CreateRunspace", Type.EmptyTypes).Invoke(null, null);
        runspaceType.GetProperty("ApartmentState").SetValue(runspace, ApartmentState.STA, null);
        var options = runspaceType.GetProperty("ThreadOptions");
        options.SetValue(runspace, Enum.Parse(options.PropertyType, "UseCurrentThread"), null);
        runspaceType.GetMethod("Open", Type.EmptyTypes).Invoke(runspace, null);

        var psType = sma.GetType("System.Management.Automation.PowerShell");
        object ps = psType.GetMethod("Create", Type.EmptyTypes).Invoke(null, null);
        psType.GetProperty("Runspace").SetValue(ps, runspace, null);
        psType.GetMethod("AddScript", new[] { typeof(string) }).Invoke(ps, new object[] { script });
        psType.GetMethod("AddArgument", new[] { typeof(object) }).Invoke(ps, new object[] { GetShellWindow().ToInt64() });
        // PowerShell has both Invoke() and Invoke<T>(): take the non-generic one
        foreach (var method in psType.GetMethods())
            if (method.Name == "Invoke" && !method.IsGenericMethod && method.GetParameters().Length == 0) {
                method.Invoke(ps, null);
                break;
            }
    }
}

[ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class DeviceEnumerator { }
[ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IDeviceEnumerator {
    int EnumAudioEndpoints(int flow, int mask, out IntPtr devices);
    int GetDefaultAudioEndpoint(int flow, int role, out IDevice device);
}
[ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IDevice {
    int Activate(ref Guid id, int context, IntPtr args, [MarshalAs(UnmanagedType.IUnknown)] out object result);
}
[ComImport, Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IEndpointVolume {
    int RegisterControlChangeNotify(IntPtr n);
    int UnregisterControlChangeNotify(IntPtr n);
    int GetChannelCount(out int count);
    int SetMasterVolumeLevel(float db, ref Guid context);
    int SetMasterVolumeLevelScalar(float level, ref Guid context);
    int GetMasterVolumeLevel(out float db);
    int GetMasterVolumeLevelScalar(out float level);
}
public static class AudioVolume {
    static IEndpointVolume Endpoint() {
        var devices = (IDeviceEnumerator)new DeviceEnumerator();
        IDevice device;
        Marshal.ThrowExceptionForHR(devices.GetDefaultAudioEndpoint(0, 1, out device));
        var id = typeof(IEndpointVolume).GUID;
        object result;
        Marshal.ThrowExceptionForHR(device.Activate(ref id, 23, IntPtr.Zero, out result));
        return (IEndpointVolume)result;
    }
    public static float Get() { float v; Marshal.ThrowExceptionForHR(Endpoint().GetMasterVolumeLevelScalar(out v)); return v; }
    public static void Set(float v) { var context = Guid.Empty; Marshal.ThrowExceptionForHR(Endpoint().SetMasterVolumeLevelScalar(v, ref context)); }
}
