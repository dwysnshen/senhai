@echo off
chcp 65001 >nul
setlocal
set "GODOT=D:\Temp\godotbin\Godot_v4.7.2-stable_win64.exe"
set "BGM_DIR=%~dp0src\assets\audio\bgm"
if not exist "%BGM_DIR%" mkdir "%BGM_DIR%"
for %%F in (bgm_hub_test.ogg bgm_combat_test.ogg bgm_boss_test.ogg) do (
  if exist "%~dp0reports\smoke-test\%%F" (
    copy /Y "%~dp0reports\smoke-test\%%F" "%BGM_DIR%\%%F" >nul
  )
)
echo 已同步 3 首背景音乐到 src\assets\audio\bgm\
if exist "%GODOT%" (
  echo 正在让 Godot 导入音频资源...
  "%GODOT%" --headless --path "%~dp0src" --import
)
echo 完成！现在导出 APK 或 EXE 都会包含背景音乐了。
pause
