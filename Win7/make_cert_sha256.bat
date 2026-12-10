@echo off
chcp 936 >nul
setlocal enableextensions
cd /d "%~dp0"

set "VER=1.4"
set "OPENSSL=..\openssl.exe"
set "PASS=123456"
set "SUBJ=/CN=MySHA256Sign"
set "DAYS=18250"
set "BITS=2048"
set "TMP_KEY=tmp_sha256.key"
set "TMP_CNF=tmp_min_sha256.cnf"
set "OUT_CER=..\code_sha256.cer"
set "OUT_PFX=..\code_sha256.pfx"

echo ==================================================
echo   Win7 专用  SHA256 证书生成器  v%VER%
echo   RSA %BITS% 位，有效期 %DAYS% 天（约 50 年）
echo ==================================================
echo.

if not exist "%OPENSSL%" (
    echo [错误] 找不到 ..\openssl.exe
    echo        请确认本 bat 位于 Win7 子目录，且上级目录有 openssl.exe
    echo.
    pause
    exit /b 1
)

(
echo [req]
echo distinguished_name = dn
echo prompt = no
echo [dn]
) > "%TMP_CNF%"
if not exist "%TMP_CNF%" (
    echo [错误] 无法写入临时配置文件，请检查当前目录写入权限
    echo.
    pause
    exit /b 1
)

echo [1/3] 生成 RSA 密钥...
"%OPENSSL%" genrsa -out "%TMP_KEY%" %BITS%
if errorlevel 1 goto ERR_KEY
if not exist "%TMP_KEY%" goto ERR_KEY

echo.
echo [2/3] 签发自签证书（SHA256）...
"%OPENSSL%" req -x509 -new -nodes -key "%TMP_KEY%" -sha256 -days %DAYS% -subj "%SUBJ%" -out "%OUT_CER%" -config "%TMP_CNF%"
if errorlevel 1 goto ERR_REQ
if not exist "%OUT_CER%" goto ERR_REQ

echo.
echo [3/3] 打包为 PFX...
"%OPENSSL%" pkcs12 -export -in "%OUT_CER%" -inkey "%TMP_KEY%" -out "%OUT_PFX%" -password pass:%PASS%
if errorlevel 1 goto ERR_PFX
if not exist "%OUT_PFX%" goto ERR_PFX

del /q "%TMP_KEY%" 2>nul
del /q "%TMP_CNF%" 2>nul

echo.
echo ==================================================
echo   SHA256 证书生成成功
echo   证书：%OUT_CER%
echo   私钥：%OUT_PFX%   口令：%PASS%
echo ==================================================
echo.
echo 下一步：运行 install_root.bat 把证书导入受信任根证书颁发机构
echo.
pause
exit /b 0

:ERR_KEY
echo.
echo [错误] RSA 密钥生成失败
echo        请检查 openssl.exe 是否可正常运行
del /q "%TMP_KEY%" 2>nul
del /q "%TMP_CNF%" 2>nul
pause
exit /b 1

:ERR_REQ
echo.
echo [错误] 证书签发失败
echo        请检查临时配置文件与 openssl 版本
del /q "%TMP_KEY%" 2>nul
del /q "%TMP_CNF%" 2>nul
pause
exit /b 1

:ERR_PFX
echo.
echo [错误] PFX 打包失败
echo        证书已生成，但私钥包未完成，请重试
del /q "%TMP_KEY%" 2>nul
del /q "%TMP_CNF%" 2>nul
pause
exit /b 1