# Launch Godot window, capture client area, optionally simulate clicks.
# Usage:
#   godot_shot.ps1 -Out shot.png
#   godot_shot.ps1 -Out shot.png -ClickSeq "500,531;133,39;200,342"
# Logical coordinates are based on the 1000x640 viewport.

param(
    [string]$Out = "shot.png",
    [string]$ClickSeq = "",
    [int]$Wait = 4500
)

Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class W {
    public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr p);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, UIntPtr e);
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }

    public static IntPtr FindGame(uint pid) {
        IntPtr found = IntPtr.Zero;
        long best = 0;
        EnumWindows(delegate(IntPtr h, IntPtr l) {
            uint p;
            GetWindowThreadProcessId(h, out p);
            if (p != pid) return true;
            if (!IsWindowVisible(h)) return true;
            RECT r;
            GetWindowRect(h, out r);
            long area = (long)(r.Right - r.Left) * (r.Bottom - r.Top);
            if (area > best) { best = area; found = h; }
            return true;
        }, IntPtr.Zero);
        return found;
    }
}
"@

$proj = Split-Path -Parent $PSScriptRoot
$exe = Join-Path (Split-Path -Parent $proj) "tools\Godot_v4.7.2-stable_win64.exe"

$proc = Get-Process -Name "Godot_v4.7.2-stable_win64" -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $proc) {
    $env:APPDATA = Join-Path (Split-Path -Parent $proj) "tools\godot-userdata"
    $proc = Start-Process -FilePath $exe -ArgumentList "--path", $proj -PassThru
    Start-Sleep -Milliseconds $Wait
}

$hwnd = [IntPtr]::Zero
for ($i = 0; $i -lt 20; $i++) {
    $hwnd = [W]::FindGame([uint32]$proc.Id)
    if ($hwnd -ne [IntPtr]::Zero) { break }
    Start-Sleep -Milliseconds 500
}
if ($hwnd -eq [IntPtr]::Zero) {
    Write-Output "ERROR: no visible game window found"
    exit 1
}
[W]::SetForegroundWindow($hwnd) | Out-Null
Start-Sleep -Milliseconds 700

$rc = New-Object W+RECT
[W]::GetClientRect($hwnd, [ref]$rc) | Out-Null
$cw = $rc.Right - $rc.Left
$ch = $rc.Bottom - $rc.Top
$pt = New-Object W+POINT
$pt.X = 0; $pt.Y = 0
[W]::ClientToScreen($hwnd, [ref]$pt) | Out-Null
$ox = $pt.X; $oy = $pt.Y

if ($ClickSeq -ne "") {
    foreach ($pair in $ClickSeq.Split(';')) {
        if ($pair.Trim() -eq "") { continue }
        $xy = $pair.Split(',')
        $lx = [double]$xy[0]; $ly = [double]$xy[1]
        $sx = $ox + [int]($lx / 1000.0 * $cw)
        $sy = $oy + [int]($ly / 640.0 * $ch)
        [W]::SetCursorPos($sx, $sy) | Out-Null
        Start-Sleep -Milliseconds 90
        [W]::mouse_event(0x0002, 0, 0, 0, [UIntPtr]::Zero)
        Start-Sleep -Milliseconds 60
        [W]::mouse_event(0x0004, 0, 0, 0, [UIntPtr]::Zero)
        Start-Sleep -Milliseconds 300
    }
    Start-Sleep -Milliseconds 1000
}

$bmp = New-Object System.Drawing.Bitmap($cw, $ch)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($ox, $oy, 0, 0, $bmp.Size)
$outPath = if ([System.IO.Path]::IsPathRooted($Out)) { $Out } else { Join-Path $proj $Out }
$bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()

Write-Output "window: ${cw}x${ch} at ${ox},${oy}"
Write-Output "saved: $outPath"
