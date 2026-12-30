param([string]$Round = "local", [string]$Godot = "$env:LOCALAPPDATA\MetroDashTools\Godot_v4.8-stable_win64_console.exe", [switch]$Import)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Split-Path $PSScriptRoot -Parent)
if ($Round -notmatch '^[a-zA-Z0-9_-]+$') { throw 'Invalid round name' }
$target = (New-Item -ItemType Directory -Force -Path "qa/$Round").FullName
if ($Import) {
  & $Godot --headless --path . --import *> qa/import.log
  if ($LASTEXITCODE) {throw "Import failed"}
}
& $Godot --path . --rendering-driver vulkan --resolution 1920x1080 --position 0,0 --disable-vsync --quit-after 450 -- "--shots=$target" *> "qa/$Round.log"
Get-Content "qa/$Round.log" -TotalCount 44
$complete = @(Select-String -Path "qa/$Round.log" -Pattern '^CAPTURE .*error=0 ')
if ($complete.Count -ne 29) { throw "Expected 29 successful captures, got $($complete.Count)" }
if ($LASTEXITCODE -or !(Test-Path "$target/axis.png") -or (Select-String -Path "qa/$Round.log" -Pattern 'SCRIPT ERROR|SHADER ERROR|^ERROR:')) {throw "Check qa/$Round.log"}

