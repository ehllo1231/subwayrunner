param([string]$Godot="$env:LOCALAPPDATA\MetroDashTools\Godot_v4.8-stable_win64_console.exe",[switch]$Staged)
# Build an isolated Godot application. Do not alter the original game, presets or exports.
$ErrorActionPreference='Stop'
Set-Location -LiteralPath (Split-Path $PSScriptRoot -Parent)
$base=(Get-Location).Path
$target=Join-Path $base "build\StationLab.exe"
if ($Staged) { $target=Join-Path $base "build\StationLab-update.exe" }
$stage=Join-Path $base "build\editor-stage"
$logdir=Join-Path $base "qa\editor"
New-Item -ItemType Directory -Force -Path $stage,$logdir | Out-Null
if (!(Test-Path -LiteralPath 'build/.gdignore')) { New-Item -ItemType File -Path 'build/.gdignore' | Out-Null }
function Invoke-StationLabGodot([string]$logName,[string]$rootPath,[string[]]$extra) {
    $log=Join-Path $logdir "$logName.log"
    & $Godot --headless --path $rootPath @extra *> $log
    if ($LASTEXITCODE -or (Select-String -CaseSensitive -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:|SHADER ERROR')) {
        Get-Content -LiteralPath $log -Tail 30
        throw "$logName failed"
    }
}
if (!(Test-Path -LiteralPath '.godot/imported')) { Invoke-StationLabGodot "project-import" $base @("--import") }
Invoke-StationLabGodot "routes" $base @("--script","res://tools/editor_test.gd","--quit-after","30")
Get-Content -LiteralPath (Join-Path $logdir "routes.log") -Tail 6
Invoke-StationLabGodot "city" $base @("--script","res://tools/city_test.gd","--quit-after","120")
$cityLog=Join-Path $logdir "city.log"
if (!(Select-String -LiteralPath $cityLog -Pattern '^CITY CHECKS [0-9]+ failures 0$')) { throw "City tests did not complete" }
Get-Content -LiteralPath $cityLog -Tail 1
Invoke-StationLabGodot "input" $base @("--script","res://tools/editor_interaction.gd","--quit-after","1200")
$inputLog=Join-Path $logdir "input.log"
if (!(Select-String -LiteralPath $inputLog -Pattern '^INPUT CHECKS [0-9]+ failures 0$')) { throw "Input tests did not complete" }
Get-Content -LiteralPath $inputLog -Tail 1
foreach ($folder in 'station','editor','runner','sfx','hall','train','core','surfaces','entrance') {
    $out=Join-Path $stage $folder
    New-Item -Path $out -ItemType Directory -Force | Out-Null
    $files=Get-ChildItem -LiteralPath $folder -File
    if ($folder -eq 'station') {
        $files=$files | Where-Object { $_.BaseName -in @('core','walk','access','locomotion','runner_body','movement_settings','footsteps','train','train_cab','hall_items','entrance','geometry','palette','play_pointer') -or $_.Extension -eq '.gdshader' }
    }
    foreach ($f in $files) {
        if ($f.Extension -notin @('.png','.jpg','.glb','.wav','.gd','.tscn','.gdshader','.svg')) {continue}
        $dest=Join-Path $out $f.Name
        if (!(Test-Path -LiteralPath $dest) -or $f.LastWriteTime -ne (Get-Item -LiteralPath $dest).LastWriteTime) {
            Copy-Item -LiteralPath $f.FullName -Destination $dest
        }
    }
}
Copy-Item -LiteralPath "editor/exit_glyphs.png.import" -Destination (Join-Path $stage "editor/exit_glyphs.png.import")
$utf8=New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText((Join-Path $stage 'project.godot'),@'
config_version=5
[application]
config/name="StationLab"
config/features=PackedStringArray("4.8", "GL Compatibility")
run/main_scene="res://editor/editor.tscn"
config/icon="res://editor/stationlab.svg"
config/use_custom_user_dir=true
config/custom_user_dir_name="MangpoK241"
[display]
window/size/viewport_width=1440
window/size/viewport_height=850
window/size/mode=2
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
'@,$utf8)
$export=[System.IO.File]::ReadAllText((Join-Path $base "export_presets.cfg")).Replace("Mangpo-Station.exe","StationLab.exe")
[System.IO.File]::WriteAllText((Join-Path $stage 'export_presets.cfg'),$export,$utf8)
Invoke-StationLabGodot "stage-import" $stage @("--import")
Invoke-StationLabGodot "smoke" $stage @("--quit-after","10")
Invoke-StationLabGodot "smoke-play" $stage @("--quit-after","12","--","--play")
Invoke-StationLabGodot "release" $stage @("--export-release","Windows Desktop",$target)
Get-Item -LiteralPath $target | Select-Object Name,Length,LastWriteTime
