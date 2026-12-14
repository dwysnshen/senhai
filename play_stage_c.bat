@echo off
chcp 65001 >nul
setlocal
cd /d "%~dp0"
powershell -NoProfile -Command "Get-ChildItem -Path '%~dp0' -Filter *.bat | Unblock-File" >nul 2>&1

if not exist "%~dp0src\project.godot" (
  echo [错误] 未找到 src\project.godot。
  echo 请先把压缩包完整解压到硬盘文件夹后再双击运行，不要在压缩包预览窗口里直接打开。
  pause
  exit /b 1
)

set "GODOT="
if defined GODOT_EXE if exist "%GODOT_EXE%" set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "D:\Temp\godotbin\Godot_v4.7.2-stable_win64.exe" set "GODOT=D:\Temp\godotbin\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT if exist "D:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT=D:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT if exist "D:\Tools\Godot_v4.7.2-stable_win64.exe" set "GODOT=D:\Tools\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT (
  for /f "delims=" %%I in ('where Godot_v4.7.2-stable_win64.exe 2^>nul') do set "GODOT=%%I"
)

if not defined GODOT (
  echo [错误] 未找到 Godot 4.7.2 可执行文件（默认查找：D:\Temp\godotbin\Godot_v4.7.2-stable_win64.exe）。
  echo 请确认 Godot 位置，或直接把 src\project.godot 拖进 Godot 编辑器按 F5 运行。
  pause
  exit /b 1
)

"%GODOT%" --path "%~dp0src" res://scenes/stage_c.tscn
if errorlevel 1 pause
