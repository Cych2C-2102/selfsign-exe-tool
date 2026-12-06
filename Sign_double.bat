@echo off
chcp 936 >nul
cd /d "%~dp0"
:: SHA1 主签名 /t Certum（老式Authenticode）
set "TSA_LEGACY=http://time.certum.pl"
:: SHA256 追加签名 /tr 微软官方RFC3161
set "TSA_RFC3161=http://timestamp.acs.microsoft.com"
set "PFX_SHA256=code_sha256.pfx"
set "PFX_SHA1=code_sha1.pfx"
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
if not exist "%PFX_SHA1%" (
    echo 错误：找不到 %PFX_SHA1%
    pause
    exit
)

if not "%~1"=="" (
    set "SRC=%~1"
    set "DRAG=1"
    goto START_SIGN
)

echo 【signtool 双签名｜顺序：SHA1主签 → SHA256追加】
echo SHA1第一层：/t Certum Authenticode
echo SHA256第二层追加：/tr Microsoft timestamp.acs.microsoft.com
echo 拖拽EXE到本bat进行签名
pause
exit

:START_SIGN
setlocal enabledelayedexpansion
echo.
echo ==============================
echo 源文件: !SRC!
set "DST=!SRC:_signed.exe=!_%random%_double_signed.exe"
copy "!SRC!" "!DST!" >nul
if !errorlevel! neq 0 (
    echo 文件复制失败
    pause
    exit
)

echo [1/2] 第一层：SHA1 主签名（无/as，/t Certum）
.\signtool sign /f "%PFX_SHA1%" /p %PASS% /fd SHA1 /t %TSA_LEGACY% "!DST!"
if !errorlevel! neq 0 (
    echo SHA1主签名失败
    pause
    exit
)

echo [2/2] 第二层：追加 SHA256 /as + /tr 微软TSA
.\signtool sign /f "%PFX_SHA256%" /p %PASS% /fd SHA256 /tr %TSA_RFC3161% /td SHA256 /as "!DST!"
if !errorlevel! neq 0 (
    echo SHA256追加签名失败
    pause
    exit
)

echo.
echo 双签名完成！顺序：SHA1(第一层) → SHA256(追加)
echo 输出文件：!DST!
echo ==============================
if !DRAG! equ 1 pause
endlocal
