@echo off
rem Android debug builds. Needs JDK 17, the Android SDK and the Godot export templates, see
rem docs\mobile.md. Set ADB_SERIAL to pick a device when more than one is connected.
rem   tools\android.cmd debug       build\android\Formic-debug.apk (arm64 + x86_64)
rem   tools\android.cmd run         install the debug APK and start it
rem   tools\android.cmd log         what the running game prints
setlocal
rem A Gradle daemon would keep the Godot console process waiting after the export.
set "GRADLE_OPTS=-Dorg.gradle.daemon=false"
cd /d "%~dp0.."
if "%ANDROID_HOME%"=="" set "ANDROID_HOME=%LOCALAPPDATA%\Android\Sdk"
set "ADB="%ANDROID_HOME%\platform-tools\adb.exe""
if not "%ADB_SERIAL%"=="" set "ADB=%ADB% -s %ADB_SERIAL%"
set "APP=eu.adruvo.formic"
set "APK=build\android\Formic-debug.apk"
if /i "%~1"=="debug" goto debug
if /i "%~1"=="run" goto run
if /i "%~1"=="log" goto log
echo Usage: tools\android.cmd debug ^| run ^| log
exit /b 1

:debug
call "%~dp0_godot.cmd" || exit /b 1
if not exist build\android mkdir build\android
if exist "%APK%" del "%APK%"
"%GODOT_BIN%" --headless --path . --import >nul 2>&1
set "TEMPLATE="
if not exist android\build\build.gradle set "TEMPLATE=--install-android-build-template"
"%GODOT_BIN%" --headless --path . %TEMPLATE% --export-debug "Android Debug" build/android/Formic-debug.apk
if not exist "%APK%" (
    echo Android export failed.
    exit /b 1
)
echo Debug APK: %APK%
exit /b 0

:run
if not exist "%APK%" (
    echo No debug APK. Run tools\android.cmd debug first.
    exit /b 1
)
%ADB% install -r "%APK%" || exit /b 1
%ADB% shell am force-stop %APP%
%ADB% shell am start -W -n %APP%/com.godot.game.GodotAppLauncher
exit /b %ERRORLEVEL%

:log
%ADB% logcat -s godot:V GodotActivity:I AndroidRuntime:E
exit /b %ERRORLEVEL%
