@echo off
chcp 936 >nul
setlocal enableextensions enabledelayedexpansion
cd /d "%~dp0"

set "VER=1.4"
set "PFX_SHA256=code_sha256.pfx"
set "PASS=123456"
set "TSA_RFC=http://timestamp.digicert.com;http://timestamp.sectigo.com;http://timestamp.globalsign.com/tsa/r6advanced1"

echo ==================================================
echo   单签名工具  v%VER%   SHA256
echo ==================================================
echo.

if not exist ".\signtool.exe" (
    echo [错误] 当前目录找不到 signtool.exe
    echo        请先准备 Windows SDK 的 signtool.exe 放到本目录
    echo.
    pause
    exit /b 1
)
if not exist "%PFX_SHA256%" (
    echo [错误] 找不到 %PFX_SHA256%
    echo        请先运行证书生成脚本
    echo.
    pause
    exit /b 1
)

if "%~1"=="" (
    echo 用法：把要签名的 EXE 文件拖到本 bat 上
    echo.
    echo 说明：仅写入 SHA256 签名，适用于 Win8 及以上系统
    echo.
    pause
    exit /b 1
)

set "SRC=%~1"
if not exist "!SRC!" (
    echo [错误] 文件不存在：!SRC!
    echo.
    pause
    exit /b 1
)
if /i not "%~x1"==".exe" (
    echo [错误] 只支持 .exe 文件：!SRC!
    echo.
    pause
    exit /b 1
)

set "DST=%~dp1%~n1_sha256_signed.exe"
set "N=0"
:CHK_NAME
if not exist "!DST!" goto SIGN_START
set /a N+=1
set "DST=%~dp1%~n1_sha256_signed_!N!.exe"
goto CHK_NAME

:SIGN_START
echo 源文件：!SRC!
echo 输出  ：!DST!
echo.

copy /y "!SRC!" "!DST!" >nul
if errorlevel 1 (
    echo [错误] 复制文件失败，请检查目标目录写入权限
    echo.
    pause
    exit /b 1
)

echo 正在写入 SHA256 签名（/fd SHA256，/tr RFC3161，/td SHA256）
set "OK=0"
for %%T in (%TSA_RFC%) do (
    if "!OK!"=="0" (
        echo       尝试时间戳：%%T
        .\signtool.exe sign /f "%PFX_SHA256%" /p %PASS% /fd SHA256 /tr %%T /td SHA256 "!DST!"
        if not errorlevel 1 set "OK=1"
        if "!OK!"=="0" echo       失败，切换下一个时间戳服务器...
    )
)
if "!OK!"=="0" (
    echo.
    echo [错误] SHA256 签名失败：所有时间戳服务器均不可用
    echo        请检查网络连通性，或改用可用的时间戳地址
    echo.
    pause
    exit /b 1
)

echo.
echo 正在校验签名...
.\signtool.exe verify /pa /all "!DST!" >nul 2>&1
if errorlevel 1 (
    echo [警告] 签名已写入，但 verify 校验未通过
    echo        常见原因：code_sha256.cer 未导入【受信任的根证书颁发机构】
) else (
    echo [通过] 签名校验正常
)

echo.
echo ==================================================
echo   SHA256 签名完成
echo   输出文件：!DST!
echo ==================================================
echo.
pause
exit /b 0