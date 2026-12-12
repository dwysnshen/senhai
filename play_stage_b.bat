@echo off
chcp 65001 >nul
set "GODOT_EXE="
if exist "D:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT_EXE=D:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT_EXE (
  for /f "delims=" %%F in ('dir /b /s "D:\Tools\Godot-4.7.2\Godot*.exe" 2^>nul') do (
    set "GODOT_EXE=%%F"
    goto :found
  )
)
:found
if not defined GODOT_EXE set "GODOT_EXE=godot"
echo 启动《精灵森海》阶段B战斗试玩: "%GODOT_EXE%"
"%GODOT_EXE%" --path "%~dp0src" --resolution 1280x720 res://scenes/stage_b.tscn
if errorlevel 1 (
  echo.
  echo 启动失败，请检查 Godot 路径。
  pause
)
