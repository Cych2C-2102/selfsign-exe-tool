@echo off
chcp 936 >nul
cd /d "%~dp0"
set "TSA_RFC3161=http://timestamp.acs.microsoft.com"
set "PFX_SHA256=code_sha256.pfx"
set "PASS=123456"

if not exist ".\signtool.exe" (
    echo 错误：找不到 signtool.exe
    pause
    exit
)
if not exist "%PFX_SHA256%" (
    echo 错误：找不到 %PFX_SHA256%
    pause
    exit
)

if not "%~1"=="" (
    set "SRC=%~1"
    set "DRAG=1"
    goto DO_SIGN
)

echo 【独立 SHA256 主签名｜不追加】
echo 拖拽 EXE 到本 bat 签名
pause
exit

:DO_SIGN
setlocal enabledelayedexpansion
echo.
echo ==============================
echo 源文件: !SRC!
set "DST=!SRC:_sha256signed.exe=!_%random%_sha256_signed.exe"
copy "!SRC!" "!DST!" >nul
if !errorlevel! neq 0 (
    echo 文件复制失败
    pause
    exit
)

echo 正在 SHA256 主签名 /tr 微软 TSA
.\signtool sign /f "%PFX_SHA256%" /p %PASS% /fd SHA256 /tr %TSA_RFC3161% /td SHA256 "!DST!"
if !errorlevel! neq 0 (
    echo SHA256 签名失败
    pause
    exit
)

echo.
echo SHA256 独立签名完成，输出：!DST!
echo ==============================
if !DRAG! equ 1 pause
endlocal