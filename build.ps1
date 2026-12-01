# Compiles ScreenSend.ahk into dist\ScreenSend.exe using Ahk2Exe.
# Ahk2Exe: https://github.com/AutoHotkey/Ahk2Exe (or install via AutoHotkey Dash > Compile)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$ahkDirs = @("$env:LOCALAPPDATA\Programs\AutoHotkey", "$env:ProgramFiles\AutoHotkey")
$ahk2exe = $ahkDirs | ForEach-Object { Get-ChildItem $_ -Recurse -Filter Ahk2Exe.exe -ErrorAction SilentlyContinue } | Select-Object -First 1
$base = $ahkDirs | ForEach-Object { Get-ChildItem $_ -Recurse -Filter AutoHotkey64.exe -ErrorAction SilentlyContinue } | Where-Object { $_.FullName -match '\\v2\\' } | Select-Object -First 1
if (-not $ahk2exe) { throw "Ahk2Exe.exe not found. Install it from AutoHotkey Dash (Compile) or https://github.com/AutoHotkey/Ahk2Exe" }
if (-not $base) { throw "AutoHotkey v2 (AutoHotkey64.exe) not found." }
New-Item -ItemType Directory -Force "$root\dist" | Out-Null
& $ahk2exe.FullName /in "$root\ScreenSend.ahk" /out "$root\dist\ScreenSend.exe" /base $base.FullName | Out-Null
if (-not (Test-Path "$root\dist\ScreenSend.exe")) { throw "Compile failed." }
Get-Item "$root\dist\ScreenSend.exe" | Select-Object FullName, Length
