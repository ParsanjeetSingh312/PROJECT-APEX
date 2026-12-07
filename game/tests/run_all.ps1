# Runs every headless test and prints a summary.
# Usage (PowerShell, from anywhere):  & <repo>\game\tests\run_all.ps1
# Needs $env:GODOT = full path to Godot_v4.7.2-stable_win64_console.exe (see CONTRIBUTING.md).

if (-not $env:GODOT) { Write-Host "Set `$env:GODOT to your Godot 4.7.2 console exe first (see CONTRIBUTING.md)."; exit 1 }
$game = Split-Path -Parent $PSScriptRoot
$tests = @("car_handling_test", "keyboard_steer_test", "track_escape_test", "track_lap_test")
$failed = 0
& $env:GODOT --headless --path $game --import 2>&1 | Out-Null   # picks up new scripts and classes
foreach ($t in $tests) {
	Write-Host "`n===== $t ====="
	& $env:GODOT --headless --path $game --fixed-fps 240 --script "res://tests/$t.gd" 2>&1 |
		Where-Object { $_ -notmatch "Unreferenced|leaked|RID alloc|Orphan|^\s*$|Godot Engine|at: unref" } |
		ForEach-Object { Write-Host $_ }
	if ($LASTEXITCODE -ne 0) { $failed++ }
}
Write-Host "`n$($tests.Count - $failed) of $($tests.Count) test scripts passed."
exit $failed
