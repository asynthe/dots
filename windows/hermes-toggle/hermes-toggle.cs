// Copilot key -> Hermes Desktop, started by PowerToys Keyboard Manager.
//   not running, or no window (tray) -> start Hermes.exe (single instance: shows its window)
//   window in the background / minimized -> bring it forward
//   window in front -> minimize it (Hermes keeps running, so work in progress survives)
// With --startup (login, HKCU Run key): start Hermes and minimize its window once, so the slow
// first load is over before the key is pressed. Pressing the key meanwhile cancels the minimize.
// Built by build.ps1 with the C# 5 compiler that ships with Windows.
using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

static class HermesToggle
{
    delegate bool EnumProc(IntPtr hwnd, IntPtr lParam);

    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr lParam);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr hwnd);
    [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr hwnd);
    [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr hwnd, uint cmd);
    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr hwnd, int index);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr hwnd);
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr hwnd, int cmd);
    [DllImport("user32.dll")] static extern short GetAsyncKeyState(int vk);
    [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
    [DllImport("kernel32.dll")] static extern IntPtr OpenProcess(uint access, bool inherit, uint pid);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    static extern bool QueryFullProcessImageName(IntPtr h, uint flags, StringBuilder path, ref uint size);

    const uint GW_OWNER = 4, PROCESS_QUERY_LIMITED_INFORMATION = 0x1000, KEYEVENTF_KEYUP = 2;
    const int GWL_EXSTYLE = -20, WS_EX_TOOLWINDOW = 0x80, SW_MINIMIZE = 6, SW_SHOWMINNOACTIVE = 7, SW_RESTORE = 9;
    const int VK_LSHIFT = 0xA0, VK_LWIN = 0x5B;

    // Full path, not the name: the CLI is also called hermes.exe.
    static readonly string Exe = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
        @"hermes\hermes-agent\apps\desktop\release\win-unpacked\Hermes.exe");

    const string Wanted = @"Local\dots-hermes-wanted";

    static bool IsHermes(IntPtr hwnd)
    {
        if (!IsWindowVisible(hwnd) || GetWindowTextLength(hwnd) == 0) return false;
        if (GetWindow(hwnd, GW_OWNER) != IntPtr.Zero) return false;
        if ((GetWindowLong(hwnd, GWL_EXSTYLE) & WS_EX_TOOLWINDOW) != 0) return false;
        uint pid;
        GetWindowThreadProcessId(hwnd, out pid);
        IntPtr h = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, pid);
        if (h == IntPtr.Zero) return false;
        try
        {
            var sb = new StringBuilder(1024);
            uint size = (uint)sb.Capacity;
            return QueryFullProcessImageName(h, 0, sb, ref size)
                && string.Equals(sb.ToString(), Exe, StringComparison.OrdinalIgnoreCase);
        }
        finally { CloseHandle(h); }
    }

    static IntPtr FindHermes()
    {
        IntPtr found = IntPtr.Zero;    // EnumWindows goes top to bottom: first hit = last used
        EnumWindows(delegate(IntPtr hwnd, IntPtr l)
        {
            if (!IsHermes(hwnd)) return true;
            found = hwnd;
            return false;
        }, IntPtr.Zero);
        return found;
    }

    static void StartHermes()
    {
        Process.Start(new ProcessStartInfo(Exe) {
            UseShellExecute = true, WorkingDirectory = Path.GetDirectoryName(Exe) });
    }

    static void Startup()
    {
        using (var wanted = new EventWaitHandle(false, EventResetMode.ManualReset, Wanted))
        {
            if (FindHermes() != IntPtr.Zero) return;
            StartHermes();
            var total = Stopwatch.StartNew();
            while (total.ElapsedMilliseconds < 180000)
            {
                if (wanted.WaitOne(100)) return;
                IntPtr hwnd = FindHermes();
                if (hwnd == IntPtr.Zero) continue;
                ShowWindow(hwnd, SW_SHOWMINNOACTIVE);
                return;
            }
        }
    }

    static void Toggle()
    {
        EventWaitHandle wanted;
        if (EventWaitHandle.TryOpenExisting(Wanted, out wanted))
            using (wanted) wanted.Set();

        IntPtr front = GetForegroundWindow();
        if (front != IntPtr.Zero && !IsIconic(front) && IsHermes(front))
        {
            ShowWindow(front, SW_MINIMIZE);
            return;
        }

        IntPtr found = FindHermes();
        if (found == IntPtr.Zero) { StartHermes(); return; }
        if (IsIconic(found)) ShowWindow(found, SW_RESTORE);
        SetForegroundWindow(found);
    }

    [STAThread]
    static void Main(string[] args)
    {
        if (args.Length > 0 && args[0] == "--startup") { Startup(); return; }

        // Holding the key repeats it and PowerToys starts us each time, some of them late: only the
        // first one acts. It stays until the key (Win + Shift + F23) is up and no more have come
        // for a moment; the others just report in and quit.
        bool first;
        using (var again = new EventWaitHandle(false, EventResetMode.AutoReset, @"Local\dots-hermes-toggle-again"))
        using (new Mutex(true, @"Local\dots-hermes-toggle", out first))
        {
            if (!first) { again.Set(); return; }
            // Unassigned key: lets us take the foreground, and stops the Win release opening Start.
            keybd_event(0xFF, 0, 0, UIntPtr.Zero);
            keybd_event(0xFF, 0, KEYEVENTF_KEYUP, UIntPtr.Zero);
            Toggle();
            var total = Stopwatch.StartNew();
            while (total.ElapsedMilliseconds < 15000)
            {
                bool repeated = again.WaitOne(250);
                bool down = GetAsyncKeyState(VK_LWIN) < 0 && GetAsyncKeyState(VK_LSHIFT) < 0;
                if (!repeated && !down) break;
            }
        }
    }
}
