@echo off
chcp 65001 >nul
set "OLD_DIR=%APPDATA%\Godot\app_userdata\精灵森海"
if exist "%OLD_DIR%" (
    echo 正在删除旧 C 盘存档目录: "%OLD_DIR%"
    rmdir /s /q "%OLD_DIR%"
    echo 已清理完成！以后存档将保存在游戏目录下的 savedata 文件夹中。
) else (
    echo 未发现旧 C 盘存档目录: "%OLD_DIR%"（可能已清理）
)
pause
