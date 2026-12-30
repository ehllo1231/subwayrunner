param([string]$Godot="$env:LOCALAPPDATA\MetroDashTools\Godot_v4.8-stable_win64_console.exe",[switch]$Staged)
$ErrorActionPreference='Stop'
Set-Location -LiteralPath (Split-Path $PSScriptRoot -Parent)
New-Item -ItemType Directory -Force -Path build | Out-Null
New-Item -ItemType File -Force -Path build/.gdignore | Out-Null
function Invoke-MangpoGodot([string]$LogName, [string[]]$GodotArguments) {
    & $Godot --headless --path . @GodotArguments *> "qa/$LogName.log"
    if ($LASTEXITCODE -or (Select-String -CaseSensitive -Path "qa/$LogName.log" -Pattern '^SCRIPT ERROR|^ERROR:|^SHADER ERROR')) {
        Get-Content "qa/$LogName.log" -Tail 24
        throw "Godot failed. See qa/$LogName.log"
    }
}
Invoke-MangpoGodot 'import' @('--import')
Invoke-MangpoGodot 'walk' @('--script','res://tools/walk_test.gd')
Get-Content qa/walk.log -Tail 1
Invoke-MangpoGodot 'controls' @('--script','res://tools/controls_test.gd','--quit-after','120')
Get-Content qa/controls.log -Tail 1
Invoke-MangpoGodot 'game-map' @('--script','res://tools/game_map_test.gd','--quit-after','360')
Get-Content qa/game-map.log -Tail 1
Invoke-MangpoGodot 'movement' @('--script','res://tools/motion_test.gd','--quit-after','120')
Get-Content qa/movement.log -Tail 6
Invoke-MangpoGodot 'panel' @('--script','res://tools/panel_test.gd','--quit-after','120')
Get-Content qa/panel.log -Tail 1
Invoke-MangpoGodot 'runner' @('--script','res://tools/runner_test.gd','--quit-after','120')
Get-Content qa/runner.log -Tail 1
Invoke-MangpoGodot 'footsteps' @('--script','res://tools/step_test.gd','--max-fps','60','--quit-after','180')
Get-Content qa/footsteps.log -Tail 1
$target=if ($Staged) {'build/Mangpo-Station-update.exe'} else {'build/Mangpo-Station.exe'}
Invoke-MangpoGodot 'export' @('--export-release','Windows Desktop',$target)
Get-Item -LiteralPath $target | Select-Object FullName,Length

