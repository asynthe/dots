// Copilot key -> Hermes Desktop, started by PowerToys Keyboard Manager.
//   hidden in the tray -> click its tray icon (fast)
//   not running, or the tray did not answer -> start Hermes.exe (single instance: shows its window)
//   window in the background / minimized -> bring it forward
//   window in front -> minimize it (Hermes keeps running, so work in progress survives)
// Each time it is shown it gets about 95% of the screen the mouse is on, same gap on all sides.
// With --full (desktop, Start and taskbar shortcuts): show it maximized instead, never minimize.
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
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr hwnd, StringBuilder name, int max);
    [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr context);
    [DllImport("user32.dll")] static extern bool GetCursorPos(out Point p);
    [DllImport("user32.dll")] static extern IntPtr MonitorFromPoint(Point p, uint flags);
    [DllImport("user32.dll")] static extern bool GetMonitorInfo(IntPtr monitor, ref MonitorInfo info);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr hwnd, out Rect r);
    [DllImport("user32.dll")] static extern bool IsZoomed(IntPtr hwnd);
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr hwnd, IntPtr after, int x, int y, int w, int h, uint flags);
    [DllImport("user32.dll")] static extern bool GetWindowPlacement(IntPtr hwnd, ref Placement p);
    [DllImport("user32.dll")] static extern bool SetWindowPlacement(IntPtr hwnd, ref Placement p);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string cls, string title);
    [DllImport("user32.dll")] static extern bool PostMessage(IntPtr hwnd, uint msg, IntPtr wParam, IntPtr lParam);
    [DllImport("user32.dll")] static extern bool AllowSetForegroundWindow(uint pid);
    [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr hwnd, int attr, out Rect r, int size);
    [DllImport("kernel32.dll")] static extern IntPtr OpenProcess(uint access, bool inherit, uint pid);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    static extern bool QueryFullProcessImageName(IntPtr h, uint flags, StringBuilder path, ref uint size);

    struct Point { public int X, Y; }
    struct Rect { public int Left, Top, Right, Bottom; }
    struct MonitorInfo { public int Size; public Rect Monitor, Work; public uint Flags; }
    struct Placement { public int Length, Flags, ShowCmd; public Point Min, Max; public Rect Normal; }

    const double Gap = 0.025;    // on every side, as a share of the work area's shorter side
    const uint SWP_NOZORDER = 4, SWP_NOACTIVATE = 0x10;
    const int SW_HIDE = 0, SW_MAXIMIZE = 3, DWMWA_EXTENDED_FRAME_BOUNDS = 9;

    const uint GW_OWNER = 4, PROCESS_QUERY_LIMITED_INFORMATION = 0x1000, KEYEVENTF_KEYUP = 2;
    const int GWL_EXSTYLE = -20, WS_EX_TOOLWINDOW = 0x80, SW_MINIMIZE = 6, SW_SHOWMINNOACTIVE = 7, SW_RESTORE = 9;
    const int VK_LSHIFT = 0xA0, VK_LWIN = 0x5B;

    // Full path, not the name: the CLI is also called hermes.exe.
    static readonly string Exe = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
        @"hermes\hermes-agent\apps\desktop\release\win-unpacked\Hermes.exe");

    const string Wanted = @"Local\dots-hermes-wanted";

    static bool IsHermes(IntPtr hwnd) { return IsWindowVisible(hwnd) && IsHermesWindow(hwnd); }

    static bool IsHermesWindow(IntPtr hwnd)
    {
        if (GetWindowTextLength(hwnd) == 0) return false;
        var name = new StringBuilder(64);
        GetClassName(hwnd, name, name.Capacity);
        if (name.ToString() != "Chrome_WidgetWin_1") return false;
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

    static IntPtr FindHermes(bool hidden = false)
    {
        IntPtr found = IntPtr.Zero;    // EnumWindows goes top to bottom: first hit = last used
        EnumWindows(delegate(IntPtr hwnd, IntPtr l)
        {
            if (!(hidden ? IsHermesWindow(hwnd) : IsHermes(hwnd))) return true;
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

    // Work area (no taskbar) of the screen the mouse is on, minus the gap. In real pixels.
    static Rect Target()
    {
        Point p;
        GetCursorPos(out p);
        var info = new MonitorInfo();
        info.Size = Marshal.SizeOf(info);
        GetMonitorInfo(MonitorFromPoint(p, 1), ref info);
        Rect r = info.Work;
        int gap = (int)(Math.Min(r.Right - r.Left, r.Bottom - r.Top) * Gap);
        r.Left += gap; r.Right -= gap;
        r.Top += gap; r.Bottom -= gap;
        return r;
    }

    // The window is a bit bigger than what is drawn (invisible resize borders): the window rect
    // that makes it look like r. Works for hidden windows too.
    static Rect Outer(IntPtr hwnd, Rect r)
    {
        Rect outer, seen;
        if (!GetWindowRect(hwnd, out outer)
            || DwmGetWindowAttribute(hwnd, DWMWA_EXTENDED_FRAME_BOUNDS, out seen, Marshal.SizeOf(typeof(Rect))) != 0) return r;
        r.Left += outer.Left - seen.Left; r.Right += outer.Right - seen.Right;
        r.Top += outer.Top - seen.Top; r.Bottom += outer.Bottom - seen.Bottom;
        return r;
    }

    // Final size while still hidden: if it is resized right after it shows, Hermes keeps drawing
    // at the first size and leaves an empty strip on the right and bottom.
    static void PlaceHidden(IntPtr hwnd)
    {
        var p = new Placement();
        p.Length = Marshal.SizeOf(p);
        if (!GetWindowPlacement(hwnd, ref p)) return;
        p.Normal = Outer(hwnd, Target());
        p.Flags = 0;
        p.ShowCmd = SW_HIDE;
        SetWindowPlacement(hwnd, ref p);
    }

    static void Place(IntPtr hwnd, bool full)
    {
        if (full) { if (!IsZoomed(hwnd)) ShowWindow(hwnd, SW_MAXIMIZE); return; }
        if (IsZoomed(hwnd)) ShowWindow(hwnd, SW_RESTORE);
        Rect now, t = Target();
        // Twice: moving to a screen with another scale resizes the window.
        for (int i = 0; i < 2; i++)
        {
            Rect o = Outer(hwnd, t);
            if (!GetWindowRect(hwnd, out now) || now.Equals(o)) return;
            SetWindowPos(hwnd, IntPtr.Zero, o.Left, o.Top, o.Right - o.Left, o.Bottom - o.Top, SWP_NOZORDER | SWP_NOACTIVATE);
        }
    }

    // Unassigned key: Windows only lets us take the foreground right after input.
    static void Nudge()
    {
        keybd_event(0xFF, 0, 0, UIntPtr.Zero);
        keybd_event(0xFF, 0, KEYEVENTF_KEYUP, UIntPtr.Zero);
    }

    // Hermes sometimes shows up without focus: the next key press would then not hide it.
    static void Focus(IntPtr hwnd)
    {
        for (int i = 0; i < 10 && GetForegroundWindow() != hwnd; i++)
        {
            if (!IsWindowVisible(hwnd) || IsIconic(hwnd)) return;    // hidden again meanwhile
            Nudge();
            SetForegroundWindow(hwnd);
            Thread.Sleep(30);
        }
    }

    // Send Hermes the message Windows sends for a click on its tray icon. Much faster than starting
    // a second Hermes.exe just to wake the first. Electron internals: if they change, this returns
    // false and we start Hermes.exe instead.
    static bool ClickTray(IntPtr hermes)
    {
        const uint TRAY_MESSAGE = 0x8001;    // WM_APP + 1
        const int WM_LBUTTONDOWN = 0x201, FIRST_ICON = 3, LAST_ICON = 10;    // new id each time the tray is turned on
        uint pid, owner;
        GetWindowThreadProcessId(hermes, out pid);
        IntPtr host = IntPtr.Zero;
        do
        {
            host = FindWindowEx(IntPtr.Zero, host, "Electron_NotifyIconHostWindow", null);
            if (host == IntPtr.Zero) return false;
            GetWindowThreadProcessId(host, out owner);
        } while (owner != pid);

        AllowSetForegroundWindow(pid);
        for (int id = FIRST_ICON; id <= LAST_ICON; id++)
            PostMessage(host, TRAY_MESSAGE, (IntPtr)id, (IntPtr)WM_LBUTTONDOWN);
        var wait = Stopwatch.StartNew();
        while (wait.ElapsedMilliseconds < 400)
        {
            if (IsWindowVisible(hermes)) return true;
            Thread.Sleep(5);
        }
        return false;
    }

    // Hermes shows its own window (it must, or the window ignores input); then size it.
    static void StartAndPlace(bool full)
    {
        IntPtr hwnd = FindHermes(true);
        if (hwnd != IntPtr.Zero && !full) PlaceHidden(hwnd);
        if (hwnd == IntPtr.Zero || !ClickTray(hwnd)) StartHermes();
        var total = Stopwatch.StartNew();
        while (total.ElapsedMilliseconds < 60000)
        {
            hwnd = FindHermes();
            if (hwnd != IntPtr.Zero && !IsIconic(hwnd)) { Place(hwnd, full); Focus(hwnd); return; }
            Thread.Sleep(5);
        }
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

    static void Toggle(bool full)
    {
        EventWaitHandle wanted;
        if (EventWaitHandle.TryOpenExisting(Wanted, out wanted))
            using (wanted) wanted.Set();

        IntPtr front = GetForegroundWindow();
        if (front != IntPtr.Zero && !IsIconic(front) && IsHermes(front))
        {
            if (full) { Place(front, true); return; }
            ShowWindow(front, SW_MINIMIZE);
            return;
        }

        IntPtr found = FindHermes();
        if (found == IntPtr.Zero) { StartAndPlace(full); return; }
        if (IsIconic(found)) ShowWindow(found, SW_RESTORE);
        Place(found, full);
        Focus(found);
    }

    [STAThread]
    static void Main(string[] args)
    {
        SetProcessDpiAwarenessContext((IntPtr)(-4));    // per monitor v2: real pixels
        if (args.Length > 0 && args[0] == "--startup") { Startup(); return; }
        bool full = args.Length > 0 && args[0] == "--full";

        // Holding the key repeats it and PowerToys starts us each time, some of them late: only the
        // first one acts. It stays until the key (Win + Shift + F23) is up and no more have come
        // for a moment; the others just report in and quit.
        bool first;
        using (var again = new EventWaitHandle(false, EventResetMode.AutoReset, @"Local\dots-hermes-toggle-again"))
        using (new Mutex(true, @"Local\dots-hermes-toggle", out first))
        {
            if (!first) { again.Set(); return; }
            Nudge();    // also stops the Win release opening Start
            Toggle(full);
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
