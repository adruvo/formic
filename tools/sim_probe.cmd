@echo off
rem Headless balance probe and simulation bench. Optional argument: scenario id or "bench".
setlocal
call "%~dp0_godot.cmd" || exit /b 1
cd /d "%~dp0.."
set NO_STEAM=1
if "%~1"=="" (
  "%GODOT_BIN%" --headless --path . -s res://tools/sim_probe.gd
) else (
  "%GODOT_BIN%" --headless --path . -s res://tools/sim_probe.gd -- %1
)
