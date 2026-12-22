@echo off
rem The first minutes of a new player with the mouse or a finger, screenshots in
rem out\newcomer\. Opens a real window.
rem   tools\newcomer.cmd               1920x1080, English, mouse
rem   tools\newcomer.cmd 1280x800 sk-touch
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "SIZE=%~1"
if "%SIZE%"=="" set "SIZE=1920x1080"
set "MODE=%~2"
if "%MODE%"=="" set "MODE=en"
"%GODOT_BIN%" --path . --resolution %SIZE% -- --size=%SIZE% --newcomer=%MODE%
exit /b %ERRORLEVEL%
