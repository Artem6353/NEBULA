param(
    [string]$GodotBin = $env:GODOT_BIN
)

$ErrorActionPreference = "Stop"

if (-not $GodotBin) {
    $candidates = @(
        "C:\Users\artem\Desktop\Godot\Godot_v4.7.2-stable_win64_console.exe",
        "C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe"
    )
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) { $GodotBin = $candidate; break }
    }
}
if (-not $GodotBin) {
    $command = Get-Command godot -ErrorAction SilentlyContinue
    if ($command) { $GodotBin = $command.Source }
}
if (-not $GodotBin) {
    throw "Godot 4.7.2 was not found. Set GODOT_BIN to the console executable."
}

Write-Host "Opening NEBULA in Godot: $GodotBin"
& $GodotBin --editor --path $PSScriptRoot
exit $LASTEXITCODE
