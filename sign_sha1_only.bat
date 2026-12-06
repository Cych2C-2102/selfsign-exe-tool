@echo off
chcp 936 >nul
cd /d "%~dp0"
set "TSA_LEGACY=http://time.certum.pl"
set "PFX_SHA1=code_sha1.pfx"
set "PASS=123456"

if not exist ".\signtool.exe" (
    echo 错误：找不到 signtool.exe
    pause
    exit
)
if not exist "%PFX_SHA1%" (
    echo 错误：找不到 %PFX_SHA1%
    pause
    exit
)

if not "%~1"=="" (
    set "SRC=%~1"
    set "DRAG=1"
    goto DO_SIGN
)

echo 【独立 SHA1 主签名｜不追加】
echo 拖拽 EXE 到本 bat 签名
pause
exit

:DO_SIGN
setlocal enabledelayedexpansion
echo.
echo ==============================
echo 源文件: !SRC!
set "DST=!SRC:_sha1signed.exe=!_%random%_sha1_signed.exe"
copy "!SRC!" "!DST!" >nul
if !errorlevel! neq 0 (
    echo 文件复制失败
    pause
    exit
)

echo 正在 SHA1 主签名 /t Certum
.\signtool sign /f "%PFX_SHA1%" /p %PASS% /fd SHA1 /t %TSA_LEGACY% "!DST!"
if !errorlevel! neq 0 (
    echo SHA1 签名失败
    pause
    exit
)

echo.
echo SHA1 独立签名完成，输出：!DST!
echo ==============================
if !DRAG! equ 1 pause
endlocal