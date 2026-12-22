param([int]$Id)
$a = (Get-Process -Id $Id).CPU; Start-Sleep 2; $p = Get-Process -Id $Id
"CPU over 2s: $($p.CPU - $a); threads $($p.Threads.Count); handles $($p.HandleCount)"
Get-CimInstance Win32_Process | Where-Object { $_.ParentProcessId -eq $Id } | ForEach-Object { "child $($_.ProcessId) $($_.CommandLine)" }
Get-CimInstance Win32_Process -Filter "Name='git.exe' or Name='nvim.exe'" | ForEach-Object { "proc $($_.ProcessId) <- $($_.ParentProcessId) $($_.CommandLine)" }
$cdb = "${env:ProgramFiles(x86)}\Windows Kits\10\Debuggers\x64\cdb.exe"
"cdb: $(Test-Path $cdb)"
Get-ChildItem (Split-Path $p.Path) | ForEach-Object Name | Out-String
if (Test-Path $cdb) { & $cdb -pv -p $Id -y (Split-Path $p.Path) -c "~*k 40; qd" | Select-Object -Last 160 }
