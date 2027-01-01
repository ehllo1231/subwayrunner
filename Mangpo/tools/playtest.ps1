# Exercise the game's F2 map picker or StationLab on an isolated Windows desktop.
# The editor and any interactive game windows continue to receive their own input.
param(
    [string]$Script='tools/gameplay_tour.gd',
    [ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$Tag='latest',
    [string]$MapPath='maps/Mangpo-Edit-20261230-205734.station',
    [string]$Pack='build/Mangpo-Station.exe',
    [string]$Godot="$env:LOCALAPPDATA\MetroDashTools\Godot_v4.8-stable_win64.exe",
    [ValidateRange(10,240)][int]$Rate=60,
    [switch]$Source,
    [switch]$Editor
)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
function Resolve-PlaytestFile([string]$Name) {
    if (-not [IO.Path]::IsPathRooted($Name)) { $Name=Join-Path $root $Name }
    return (Get-Item -LiteralPath $Name -ErrorAction Stop).FullName
}
if ($Editor) {
    if (!$PSBoundParameters.ContainsKey('Script')) { $Script='tools/editor_city_playtest.gd' }
    if (!$PSBoundParameters.ContainsKey('Pack')) { $Pack='build/StationLab.exe' }
    if (!$PSBoundParameters.ContainsKey('Tag')) { $Tag='city-'+(Get-Date -Format yyyyMMdd-HHmmss) }
}
$exe=Resolve-PlaytestFile $Godot
$replay=Resolve-PlaytestFile $Script
$map=Resolve-PlaytestFile $MapPath
$folder=if ($Editor) {'editor'} else {'gameplay'}
$out=Join-Path $root "qa\$folder\$Tag"
if ($Editor -and (Test-Path -LiteralPath $out)) { throw 'Choose a new -Tag for the editor captures' }
New-Item -Path $out -ItemType Directory -Force | Out-Null
$log=Join-Path $out 'session.log'
$mapHash=(Get-FileHash -LiteralPath $map).Hash
$renderer=if ($Editor) {
    '--single-window --rendering-method gl_compatibility --rendering-driver opengl3 --resolution 1600x900'
} else { '--rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720' }
$arguments='--path . --display-driver windows '+$renderer+' --audio-driver Dummy --fixed-fps '+$Rate+' --quit-after 12000 --log-file "'+$log+'" --script "'+$replay+'"'
if (-not $Source) {
    $game=Resolve-PlaytestFile $Pack
    $arguments+=' --main-pack "'+$game+'"'
    Write-Output "Game $game $((Get-FileHash -LiteralPath $game).Hash)"
}
$arguments+=' -- "'+$map+'" "'+$out+'"'
Write-Output "Station $mapHash"
if (-not ('MangpoPlaytestDesktop' -as [type])) {
$desktopSource=@'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;
public class MangpoPlaytestDesktop {
  [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)]
  struct STARTUPINFO { public int cb; public string reserved,desktop,title; public int x,y,w,h,cols,rows,color,flags; public short show,cb2; public IntPtr reserved2,stdin,stdout,stderr; }
  [StructLayout(LayoutKind.Sequential)]
  struct ProcessInfo {public IntPtr process,thread; public uint pid,tid;}
  [DllImport("user32.dll",CharSet=CharSet.Unicode,SetLastError=true)] static extern IntPtr CreateDesktop(string name, IntPtr device,IntPtr devmode,uint flags,uint access,IntPtr attrs);
  [DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr desktop);
  [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)] static extern bool CreateProcess(string file,StringBuilder line,IntPtr processAttrs,IntPtr threadAttrs,bool inherit,uint flags,IntPtr env,string cwd,ref STARTUPINFO startup,out ProcessInfo p);
  [DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr h,uint ms);
  [DllImport("kernel32.dll")] static extern bool GetExitCodeProcess(IntPtr h, out uint code);
  [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
  public static uint Run(string exe, string args,string path) {
    var start=new STARTUPINFO();
    start.cb=Marshal.SizeOf(start);
    start.show=0; start.flags=1;
    start.desktop="Mangpo_Playtest_"+Guid.NewGuid().ToString("N");
    var desk=CreateDesktop(start.desktop,IntPtr.Zero,IntPtr.Zero,0,0x00c7,IntPtr.Zero);
    if (desk==IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
    try {
      ProcessInfo p;
      if (!CreateProcess(exe,new StringBuilder("\""+exe+"\" "+args),IntPtr.Zero,IntPtr.Zero,false,0x08000000,IntPtr.Zero,path,ref start,out p)) throw new Win32Exception(Marshal.GetLastWin32Error());
      try {
        // Godot has its own frame limit. Keep the replay slot until the
        // process exits, even on a machine rendering very slowly.
        if (WaitForSingleObject(p.process,0xffffffff)!=0) throw new Win32Exception(Marshal.GetLastWin32Error());
        uint code;
        if (!GetExitCodeProcess(p.process,out code)) throw new Win32Exception(Marshal.GetLastWin32Error());
        return code;
      } finally { CloseHandle(p.thread); CloseHandle(p.process); }
    } finally { CloseDesktop(desk); }
  }
}
'@
Add-Type -TypeDefinition $desktopSource
}
# Two game scenes in parallel can exhaust both VRAM and system memory on this PC.
$slot=[System.Threading.Mutex]::new($false,'Local\Mangpo_F2_Replay')
$held=$false
$originalData=$env:APPDATA
try {
    try { $held=$slot.WaitOne(610000) }
    catch [System.Threading.AbandonedMutexException] { $held=$true }
    if (-not $held) { throw 'Another F2 replay is still running' }
    if ($Editor) {
        $env:APPDATA=Join-Path $out 'profile'
        New-Item -Path $env:APPDATA -ItemType Directory -Force | Out-Null
    }
    $result=[MangpoPlaytestDesktop]::Run($exe,$arguments,$root)
} finally {
    if ($Editor) { $env:APPDATA=$originalData }
    if ($held) { $slot.ReleaseMutex() }
    $slot.Dispose()
}
if ((Get-FileHash -LiteralPath $map).Hash -ne $mapHash) { throw 'Map changed during replay' }
Get-Content -LiteralPath $log -Encoding UTF8 -Tail 38
if ($result -or (Select-String -CaseSensitive -LiteralPath $log -Pattern '^SCRIPT ERROR|^ERROR:|^SHADER ERROR')) {
    throw "Playtest failed ($result). See $log"
}
if ($Editor -and $Script -eq 'tools/editor_city_playtest.gd' -and
    !(Select-String -LiteralPath $log -Pattern '^EDITOR CITY CHECKS [0-9]+ failures 0$')) {
    throw "Editor replay did not complete. See $log"
}
Write-Output "Capture folder $out"
