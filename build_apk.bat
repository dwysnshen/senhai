@echo off
chcp 65001 >nul
setlocal
set "GODOT=D:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  echo [错误] 未找到 Godot 4.7.2: %GODOT%
  pause
  exit /b 1
)
if not exist "%~dp0build" mkdir "%~dp0build"
echo 正在导出《精灵森海》Android 测试包...
"%GODOT%" --headless --path "%~dp0src" --export-debug "Android" "%~dp0build\senhai_test.apk"
if errorlevel 1 (
  echo.
  echo [提示] 导出失败。请先在 Godot 编辑器里完成一次性配置：
  echo   1. 菜单栏 Editor -^> Manage Export Templates，下载安装 4.7.2 导出模板；
  echo   2. 菜单栏 Editor -^> Editor Settings -^> Export -^> Android，
  echo      填入 Android SDK 路径，并生成/指定一个 debug.keystore。
  pause
  exit /b 1
)
echo.
echo [成功] 已生成 APK: %~dp0build\senhai_test.apk
pause
