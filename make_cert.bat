@echo off
chcp 936 >nul
cd /d "%~dp0"

if not exist "%~dp0make_cert.ps1" (
    echo ==================================================
    echo   [错误] 找不到 make_cert.ps1
    echo   请确认本 bat 与 make_cert.ps1、openssl.exe
    echo   在同一个文件夹里。
    echo ==================================================
    echo.
    pause
    exit /b 1
)

if not exist "%~dp0openssl.exe" (
    echo ==================================================
    echo   [错误] 找不到 openssl.exe
    echo   请把 openssl.exe 以及 libcrypto / libssl 两个 dll
    echo   一起放到本目录。
    echo ==================================================
    echo.
    pause
    exit /b 1
)

echo 启动证书生成向导，非管理员时会弹窗申请管理员权限...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0make_cert.ps1"
exit /b 0
