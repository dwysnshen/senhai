@echo off
cd /d "%~dp0"
powershell -NoProfile -Command "Get-ChildItem -Path '%~dp0' -Filter *.bat | Unblock-File" >nul 2>&1
D:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe --path src res://scenes/stage_c.tscn
pause
