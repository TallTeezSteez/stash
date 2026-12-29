# Starts Stash on a real Windows with a history of its own, copies a few things, opens the window
# and takes a picture of the screen. Fails if it doesn't start, save or show anything.
param([string]$Exe, [string]$Out = "shots")
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
New-Item -ItemType Directory -Force $Out | Out-Null
$Exe = (Resolve-Path $Exe).Path
$data = Join-Path ([IO.Path]::GetTempPath()) "stash-start-test"
Remove-Item $data -Recurse -Force -ErrorAction SilentlyContinue
$env:STASH_DATA_DIR = $data
$env:RUST_LOG = "info"

function Shot($name) {
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $bmp.Save((Join-Path $Out "$name.png"))
    $g.Dispose(); $bmp.Dispose()
}

$app = Start-Process $Exe -PassThru -RedirectStandardError (Join-Path $Out "log.txt")
Start-Sleep 12
if ($app.HasExited) { Get-Content (Join-Path $Out "log.txt"); throw "It didn't start" }

foreach ($text in "Meeting moved to Thursday 3 pm", "#f5a524", "https://github.com/sabrogden/Ditto", "winget install -e --id Ditto.Ditto") {
    Set-Clipboard -Value $text
    Start-Sleep 2
}
$picture = New-Object System.Drawing.Bitmap 640, 360
$g = [System.Drawing.Graphics]::FromImage($picture); $g.Clear([System.Drawing.Color]::SteelBlue); $g.Dispose()
[System.Windows.Forms.Clipboard]::SetImage($picture)
Start-Sleep 3

Start-Process $Exe -ArgumentList "--show" -Wait
Start-Sleep 6
Shot "window"

if (-not (Test-Path (Join-Path $data "history.db"))) { throw "It has no history" }
Get-Content (Join-Path $Out "log.txt")
if (Select-String -Path (Join-Path $Out "log.txt") -Pattern "panicked") { throw "It crashed" }
$settings = Join-Path $data "settings.json"
if (Test-Path $settings) { Get-Content $settings | Select-String "hotkey_activate|activate_2|copy_app_exclude" }
Stop-Process -Id $app.Id -Force
