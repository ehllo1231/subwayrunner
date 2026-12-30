# Compare paired F2 runs. The number of screenshots can differ, the inputs cannot.
param(
    [string]$Before='agent-route-before',
    [string]$After='agent-route-after',
    [switch]$Floor
)
$ErrorActionPreference='Stop'
$root=Join-Path (Split-Path -Parent $PSScriptRoot) 'qa\gameplay'
$csv=if ($Floor) {'floor.csv'} else {'motion.csv'}
function Read-Playtrace([string]$Tag) {
    $dir=Join-Path $root $Tag
    $end=if ($Floor) {'^FLOOR REPLAY COMPLETE'} else {'^F2 tour .*route deviations 0'}
    if (-not (Select-String -LiteralPath (Join-Path $dir 'session.log') -Pattern $end)) {
        throw "Incomplete playtest or route deviation in $Tag"
    }
    Import-Csv -LiteralPath (Join-Path $dir $csv) -Encoding UTF8
}
$first=@(Read-Playtrace $Before)
$last=@(Read-Playtrace $After)
if (-not $first.Count -or $first.Count -ne $last.Count) { throw 'Mismatched trace length' }
$columns=if ($Floor) { 'zone','frame' } else { 'tick','leg','jump','speed' }
$columns+='x','y','z','cam_x','cam_y','cam_z','pitch','yaw','roll','fov'
for ($i=0; $i -lt $first.Count; $i++) {
    foreach ($column in $columns) {
        if ($null -eq $first[$i].$column -or $first[$i].$column -cne $last[$i].$column) {
            throw "Movement changed in $column at sample $($i+1)"
        }
    }
}
Write-Output "Matched movement and camera at all $($first.Count) samples."
if ($Floor) {
    foreach ($region in ($last | Group-Object -Property zone)) {
        $old=@($first | Where-Object { $_.zone -eq $region.Name })
        $current=$region.Group
        $rim=($current | Measure-Object -Property rim_samples -Sum).Sum
        $delta=($current | Select-Object -Skip 1 | Measure-Object -Property mean_delta -Average).Average
        $prior=($old | Select-Object -Skip 1 | Measure-Object -Property mean_delta -Average).Average
        Write-Output ('{0}: mean brightness change {1:N3} -> {2:N3}, exposed rim samples {3}' -f $region.Name,$prior,$delta,$rim)
        if ($rim -gt 0) { throw "Visible slab rim in $($region.Name)" }
    }
}
