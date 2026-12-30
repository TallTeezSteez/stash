# Uses Stash on a real Windows, with a history of its own: copies a few things, opens the window
# with its key, searches, and pastes into another program. Takes pictures on the way. Fails if any
# of it doesn't work.
param([string]$Exe, [string]$Out = "shots", [switch]$PrintPictures)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public static class Win {
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
    delegate bool Each(IntPtr h, IntPtr p);
    [DllImport("user32.dll")] static extern bool EnumWindows(Each e, IntPtr p);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
    // The largest window of a process that can be seen, or null.
    public static int[] Seen(uint pid) {
        int[] best = null;
        EnumWindows((h, p) => {
            uint owner; RECT r;
            GetWindowThreadProcessId(h, out owner);
            if (owner == pid && IsWindowVisible(h) && GetWindowRect(h, out r)) {
                int w = r.R - r.L, t = r.B - r.T;
                if (w > 200 && t > 200 && (best == null || w * t > best[2] * best[3])) best = new[] { r.L, r.T, w, t };
            }
            return true;
        }, IntPtr.Zero);
        return best;
    }
    public static void Press(params byte[] keys) {
        foreach (var k in keys) { keybd_event(k, 0, 0, UIntPtr.Zero); System.Threading.Thread.Sleep(40); }
        for (int i = keys.Length - 1; i >= 0; i--) { keybd_event(keys[i], 0, 2, UIntPtr.Zero); System.Threading.Thread.Sleep(40); }
    }
}
"@
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path
$Exe = (Resolve-Path $Exe).Path
$log = Join-Path $Out "log.txt"
$data = Join-Path ([IO.Path]::GetTempPath()) "stash-start-test"
Remove-Item $data -Recurse -Force -ErrorAction SilentlyContinue
$env:STASH_DATA_DIR = $data
$env:RUST_LOG = "stash=debug"
$app = $null

function Shot($name) {
    $r = [Win]::Seen($app.Id)
    if ($r) { $b = New-Object System.Drawing.Rectangle ([Math]::Max(0, $r[0] - 12)), ([Math]::Max(0, $r[1] - 12)), ($r[2] + 24), ($r[3] + 24) }
    else { $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds }
    $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $file = Join-Path $Out "$name.jpg"
    $bmp.Save($file, [System.Drawing.Imaging.ImageFormat]::Jpeg)
    $g.Dispose(); $bmp.Dispose()
    if ($PrintPictures) {
        $text = [Convert]::ToBase64String([IO.File]::ReadAllBytes($file))
        for ($i = 0; $i -lt $text.Length; $i += 4000) { Write-Host "PICTURE $name $($text.Substring($i, [Math]::Min(4000, $text.Length - $i)))" }
    }
}
function Fail($why) { Shot "failed"; Get-Content $log; if ($app -and -not $app.HasExited) { Stop-Process -Id $app.Id -Force }; throw $why }
function Until($what, [scriptblock]$test) {
    foreach ($i in 1..40) { if (& $test) { Write-Host "ok: $what"; return }; Start-Sleep -Milliseconds 500 }
    Fail "not so: $what"
}
function Clips { node --no-warnings -e "const {DatabaseSync}=require('node:sqlite');const d=new DatabaseSync(process.argv[1],{readOnly:true});console.log(d.prepare('SELECT kind, description, source_app FROM clips ORDER BY id').all().map(c=>[c.kind,c.description,c.source_app].join(' | ')).join('\n'))" (Join-Path $data "history.db") }

$app = Start-Process $Exe -PassThru -RedirectStandardError $log
Start-Sleep 10
if ($app.HasExited) { Fail "It didn't start" }

foreach ($text in "Meeting moved to Thursday 3 pm", "#f5a524", "https://github.com/sabrogden/Ditto", "winget install -e --id Ditto.Ditto") {
    Set-Clipboard -Value $text
    Start-Sleep 2
}
$picture = New-Object System.Drawing.Bitmap 640, 360
$g = [System.Drawing.Graphics]::FromImage($picture); $g.Clear([System.Drawing.Color]::SteelBlue); $g.Dispose()
[System.Windows.Forms.Clipboard]::SetImage($picture)
Until "everything that was copied is saved" { @(Clips).Count -ge 5 }
Clips

# A program to paste into. It writes down what is in its box.
$typed = Join-Path $Out "typed.txt"
$ready = Join-Path $Out "ready.txt"
$box = Join-Path $Out "box.ps1"
@"
Add-Type -AssemblyName System.Windows.Forms
`$f = New-Object System.Windows.Forms.Form; `$f.Text = 'Paste here'; `$f.TopMost = `$false
`$t = New-Object System.Windows.Forms.TextBox; `$t.Multiline = `$true; `$t.Dock = 'Fill'; `$f.Controls.Add(`$t)
`$t.Add_TextChanged({ [IO.File]::WriteAllText('$typed', `$t.Text) })
`$f.Add_Shown({ `$f.Activate(); `$t.Focus(); [IO.File]::WriteAllText('$ready', 'yes') })
[System.Windows.Forms.Application]::Run(`$f)
"@ | Set-Content $box
$other = Start-Process pwsh -ArgumentList "-NoProfile", "-STA", "-File", $box -PassThru
Until "the other program is there" { Test-Path $ready }
Start-Sleep 2
[System.Windows.Forms.SendKeys]::SendWait("Copied from here")
Start-Sleep 1
[System.Windows.Forms.SendKeys]::SendWait("^a")
[System.Windows.Forms.SendKeys]::SendWait("^c")
Until "a clip says which program it is from" { @(Clips) -contains "text | Copied from here | pwsh.exe" }

[Win]::Press(0x11, 0x12, 0x56)  # Ctrl + Alt + V
Until "Ctrl + Alt + V opens the window" { [Win]::Seen($app.Id) }
Start-Sleep 3
Write-Host "window: $([Win]::Seen($app.Id) -join ', ')"
Shot "window"
[System.Windows.Forms.SendKeys]::SendWait("meeting")
Start-Sleep 2
Shot "search"
[System.Windows.Forms.SendKeys]::SendWait("{ENTER}")
Until "Enter pastes the clip into the other program" { (Test-Path $typed) -and (Get-Content $typed -Raw) -eq "Meeting moved to Thursday 3 pm" }
Until "and the window is gone" { -not [Win]::Seen($app.Id) }

# Win + V, which is Windows' own unless it was taken from it. It is only reported.
[Win]::Press(0x5B, 0x56)
Start-Sleep 3
Write-Host "Win + V opens it here: $([bool][Win]::Seen($app.Id))"

Stop-Process -Id $other.Id -Force
Get-Content $log
if (Select-String -Path $log -Pattern "panicked") { Fail "It crashed" }
Stop-Process -Id $app.Id -Force
