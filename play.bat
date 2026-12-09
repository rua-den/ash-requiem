@echo off
rem Launch ASH REQUIEM standalone (outside the editor's embedded Game tab),
rem so fullscreen and resolution settings work. Set GODOT_BIN to override.
setlocal
if "%GODOT_BIN%"=="" set "GODOT_BIN=D:\stu\gd\Godot_v4.7.2-stable_win64\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_BIN%" (
  echo Godot not found at "%GODOT_BIN%". Set GODOT_BIN to your Godot 4.7 executable.
  pause
  exit /b 1
)
start "" "%GODOT_BIN%" --path "%~dp0"
