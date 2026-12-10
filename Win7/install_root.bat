@echo off
chcp 936 >nul
setlocal enableextensions enabledelayedexpansion
cd /d "%~dp0"

set "VER=1.4"
set "CER_SHA1=..\code_sha1.cer"
set "CER_SHA256=..\code_sha256.cer"
set "OK=0"
set "FAIL=0"

echo ==================================================
echo   证书导入工具  v%VER%   导入到受信任根证书颁发机构
echo ==================================================
echo.

fltmc >nul 2>&1
if errorlevel 1 (
    echo [错误] 需要管理员权限
    echo        请右键本文件，选择"以管理员身份运行"
    echo.
    pause
    exit /b 1
)

if not exist "%CER_SHA1%" if not exist "%CER_SHA256%" (
    echo [错误] 上级目录既没有 code_sha1.cer 也没有 code_sha256.cer
    echo        请先运行 make_cert_sha1.bat 或 make_cert_sha256.bat 生成证书
    echo.
    pause
    exit /b 1
)

if not exist "%CER_SHA1%" goto SKIP1
echo 正在导入 SHA1 证书...
certutil -addstore -f root "%CER_SHA1%" >nul
if errorlevel 1 goto FAIL1
echo [成功] SHA1 证书已导入
set /a OK+=1
goto NEXT2

:FAIL1
echo [失败] SHA1 证书导入失败，请确认文件未被损坏
set /a FAIL+=1

:NEXT2
if not exist "%CER_SHA256%" goto SKIP2
echo.
echo 正在导入 SHA256 证书...
certutil -addstore -f root "%CER_SHA256%" >nul
if errorlevel 1 goto FAIL2
echo [成功] SHA256 证书已导入
set /a OK+=1
goto DONE

:FAIL2
echo [失败] SHA256 证书导入失败，请确认文件未被损坏
set /a FAIL+=1
goto DONE

:SKIP1
echo [跳过] 未找到 SHA1 证书：%CER_SHA1%
goto NEXT2

:SKIP2
echo [跳过] 未找到 SHA256 证书：%CER_SHA256%

:DONE
echo.
echo ==================================================
echo   导入结束：成功 !OK! 项，失败 !FAIL! 项
echo ==================================================
echo.
echo 提示：系统仍提示"未知发布者"时，请刷新证书存储或重新登录后再试
echo.
pause
if !FAIL! gtr 0 exit /b 1
exit /b 0