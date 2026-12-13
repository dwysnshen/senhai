@echo off
chcp 65001 >nul
setlocal
set "GODOT=D:\Temp\godotbin\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  echo [错误] 未找到 Godot 4.7.2: %GODOT%
  pause
  exit /b 1
)
set "BGM_DIR=%~dp0src\assets\audio\bgm"
if not exist "%BGM_DIR%" mkdir "%BGM_DIR%"
set "NEED_IMPORT=0"
for %%F in (bgm_hub_test.ogg bgm_combat_test.ogg bgm_boss_test.ogg) do (
  if not exist "%BGM_DIR%\%%F" if exist "%~dp0reports\smoke-test\%%F" (
    copy /Y "%~dp0reports\smoke-test\%%F" "%BGM_DIR%\%%F" >nul
    set "NEED_IMPORT=1"
  )
)
if "%NEED_IMPORT%"=="1" (
  echo 正在导入背景音乐资源...
  "%GODOT%" --headless --path "%~dp0src" --import
)
if not exist "%~dp0build" mkdir "%~dp0build"
echo 正在导出《精灵森海》Android 测试包...
"%GODOT%" --headless --path "%~dp0src" --export-debug "Android" "%~dp0build\senhai_test.apk"
if errorlevel 1 (
  echo.
  echo [提示] 导出失败。请先在 Godot 编辑器里完成一次性配置，或在编辑器内点 项目 -^> 导出。
  pause
  exit /b 1
)
echo.
echo [成功] 已生成 APK: %~dp0build\senhai_test.apk
pause
