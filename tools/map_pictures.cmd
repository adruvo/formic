@echo off
rem Renders the pictures of the colony map into assets\maps. Opens a real window.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --path . --resolution 1280x800 -- --map-pictures || exit /b 1
"%GODOT_BIN%" --headless --path . --import >nul 2>&1
exit /b 0
