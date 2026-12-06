@echo off
chcp 936 >nul
cd /d "%~dp0"
setlocal

set "OPENSSL=..\openssl.exe"
set "PASS=123456"
set "SUBJ=/CN=MyRetroSHA1Sign"
set "DAYS=18250"
set "BITS=2048"

set "TMP_KEY=tmp_sha1.key"
set "OUT_CER=..\code_sha1.cer"
set "OUT_PFX=..\code_sha1.pfx"
set "TMP_CNF=tmp_min.cnf"

if not exist "%OPENSSL%" (
    echo 错误：找不到 openssl.exe，需要放在上级目录
    pause
    exit /b 1
)

:: 生成最小合法openssl配置，满足distinguished_name要求
(
echo [req]
echo distinguished_name = dn
echo prompt = no
echo [dn]
) > "%TMP_CNF%"

"%OPENSSL%" genrsa -out "%TMP_KEY%" %BITS%
"%OPENSSL%" req -x509 -new -nodes -key "%TMP_KEY%" -sha1 -days %DAYS% -subj "%SUBJ%" -out "%OUT_CER%" -config "%TMP_CNF%"
ping -n 2 127.0.0.1 >nul
"%OPENSSL%" pkcs12 -export -in "%OUT_CER%" -inkey "%TMP_KEY%" -out "%OUT_PFX%" -password pass:%PASS%

echo.
echo SHA1证书生成完成：
echo CER: %OUT_CER%
echo PFX: %OUT_PFX%
echo.

del /q "%TMP_KEY%"
del /q "%TMP_CNF%"
echo 临时文件已自动清理
pause
endlocal
