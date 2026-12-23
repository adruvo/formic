@echo off
rem Renders the faces of the story into assets\portraits. Opens a window for a moment.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --path . --resolution 320x320 -s res://tools/build_portraits.gd -- %*
exit /b %ERRORLEVEL%
