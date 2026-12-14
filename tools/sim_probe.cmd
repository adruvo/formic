@echo off
rem Headless balance probe and simulation bench. Optional argument: scenario id, "bench",
rem "search" or "search:ID" (every single change of a board, takes minutes).
setlocal
call "%~dp0_godot.cmd" || exit /b 1
cd /d "%~dp0.."
set NO_STEAM=1
set "FIRST=%~1"
if "%FIRST:~0,6%"=="search" (
  "%GODOT_BIN%" --headless --path . -s res://tools/sim_search.gd -- %1
) else if "%~1"=="" (
  "%GODOT_BIN%" --headless --path . -s res://tools/sim_probe.gd
) else (
  "%GODOT_BIN%" --headless --path . -s res://tools/sim_probe.gd -- %1
)
