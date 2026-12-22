@echo off
rem Pictures of fixed moments in out\look\, or the frame time bench. Opens a real window.
rem   tools\look.cmd                       all moments at 1920x1080
rem   tools\look.cmd 1280x800 beetle       moments whose name starts with "beetle"
rem   tools\look.cmd 1920x1080 bench       2000 ants, vsync off, mean and p95
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "SIZE=%~1"
if "%SIZE%"=="" set "SIZE=1920x1080"
set "WHAT=%~2"
if "%WHAT%"=="" set "WHAT=all"
"%GODOT_BIN%" --path . --resolution %SIZE% -- --size=%SIZE% --look=%WHAT% %3 %4
exit /b %ERRORLEVEL%
