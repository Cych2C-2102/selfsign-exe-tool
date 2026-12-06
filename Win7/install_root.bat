@echo off
chcp 936 >nul
cd /d "%~dp0"
setlocal

set "CER_SHA1=..\code_sha1.cer"
set "CER_SHA256=..\code_sha256.cer"

:: 检测管理员权限
fltmc >nul 2>&1 || (
    echo 【需要管理员权限】请右键，以管理员身份运行此脚本！
    pause
    exit /b 1
)

echo ======================================
echo 正在导入 SHA1 证书到 受信任根证书存储（强制覆盖）
certutil -addstore -f root "%CER_SHA1%"
echo.
echo 正在导入 SHA256 证书到 受信任根证书存储（强制覆盖）
certutil -addstore -f root "%CER_SHA256%"
echo ======================================
echo.
echo 导入完成！
echo 提示：系统弹出安全警告时，请选择【是】信任证书
echo.
pause
endlocal
