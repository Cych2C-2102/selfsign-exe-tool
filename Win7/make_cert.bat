@echo off
chcp 936 >nul
setlocal enableextensions enabledelayedexpansion
cd /d "%~dp0"

set "VER=1.5"
set "OPENSSL=..\openssl.exe"
set "PASS=123456"

:CHOOSE
cls
echo ==================================================
echo    Win7 专用  自签代码签名证书生成工具   v%VER%
echo ==================================================
echo.
echo  两套证书只按需生成其一即可，签名流程共用同一套文件。
echo.
echo   [1] RSA 2048 + SHA1
echo       有效期 18250 天（约 50 年）
echo       Windows 7 等老系统兼容优先，要签 Win7 能认的包选它
echo.
echo   [2] RSA 4096 + SHA256
echo       有效期 18250 天（约 50 年）
echo       密钥更强，Windows 8 / 10 / 11 首选
echo.
echo   [0] 退出
echo.
echo ==================================================
set "CH="
set /p "CH=请输入序号（1 / 2 / 0）后回车："

if "%CH%"=="1" goto SET_SHA1
if "%CH%"=="2" goto SET_SHA256
if "%CH%"=="0" exit /b 0
echo.
echo [提示] 只能输入 1、2 或 0，请重新输入
timeout /t 2 >nul
goto CHOOSE

:SET_SHA1
set "HASH=sha1"
set "HASHNAME=SHA1"
set "BITS=2048"
set "DAYS=18250"
set "SUBJ=/CN=MyRetroSHA1Sign"
set "LABEL=SHA1 / RSA 2048"
set "TMP_KEY=tmp_sha1.key"
set "TMP_CNF=tmp_min_sha1.cnf"
set "OUT_CER=..\code_sha1.cer"
set "OUT_PFX=..\code_sha1.pfx"
goto GEN

:SET_SHA256
set "HASH=sha256"
set "HASHNAME=SHA256"
set "BITS=4096"
set "DAYS=18250"
set "SUBJ=/CN=MySHA256Sign"
set "LABEL=SHA256 / RSA 4096"
set "TMP_KEY=tmp_sha256.key"
set "TMP_CNF=tmp_min_sha256.cnf"
set "OUT_CER=..\code_sha256.cer"
set "OUT_PFX=..\code_sha256.pfx"
goto GEN

:GEN
cls
echo ==================================================
echo   即将生成：%LABEL%
echo   有效期：%DAYS% 天（约 50 年）
echo   输出位置：上级目录 code_sha1 / code_sha256
echo ==================================================
echo.

if not exist "%OPENSSL%" (
    echo [错误] 找不到 %OPENSSL%
    echo        请确认本 bat 位于 Win7 子目录，且上级目录里有 openssl.exe
    echo.
    pause
    goto CHOOSE
)

(
echo [req]
echo distinguished_name = dn
echo prompt = no
echo [dn]
) > "%TMP_CNF%"
if not exist "%TMP_CNF%" (
    echo [错误] 无法写入临时配置文件，请检查当前目录写权限
    echo.
    pause
    goto CHOOSE
)

echo [1/3] 生成 RSA %BITS% 位私钥 ...
"%OPENSSL%" genrsa -out "%TMP_KEY%" %BITS%
if errorlevel 1 goto ERR_KEY
if not exist "%TMP_KEY%" goto ERR_KEY

echo.
echo [2/3] 自签证书（%HASHNAME%）...
"%OPENSSL%" req -x509 -new -nodes -key "%TMP_KEY%" -%HASH% -days %DAYS% -subj "%SUBJ%" -out "%OUT_CER%" -config "%TMP_CNF%"
if errorlevel 1 goto ERR_REQ
if not exist "%OUT_CER%" goto ERR_REQ

echo.
echo [3/3] 打包为 PFX ...
"%OPENSSL%" pkcs12 -export -in "%OUT_CER%" -inkey "%TMP_KEY%" -out "%OUT_PFX%" -password pass:%PASS%
if errorlevel 1 goto ERR_PFX
if not exist "%OUT_PFX%" goto ERR_PFX

del /q "%TMP_KEY%" 2>nul
del /q "%TMP_CNF%" 2>nul

echo.
echo ==================================================
echo   %LABEL% 证书生成成功
echo   证书：%OUT_CER%
echo   私钥：%OUT_PFX%   口令：%PASS%
echo ==================================================
echo.
echo 下一步：用管理员身份运行 install_root.bat，把证书导入受信任的根证书颁发机构
echo.
echo 按任意键返回菜单（选 0 退出，也可以接着生成另一套）
pause >nul
goto CHOOSE

:ERR_KEY
echo.
echo [错误] RSA 私钥生成失败
echo        检查 openssl.exe 是否能单独运行（缺 dll 会直接报错）
del /q "%TMP_KEY%" 2>nul
del /q "%TMP_CNF%" 2>nul
echo.
pause
goto CHOOSE

:ERR_REQ
echo.
echo [错误] 证书签发失败
echo        检查临时配置文件与 openssl 版本
del /q "%TMP_KEY%" 2>nul
del /q "%TMP_CNF%" 2>nul
echo.
pause
goto CHOOSE

:ERR_PFX
echo.
echo [错误] PFX 打包失败
echo        证书已生成，但私钥包没有完成，请重试
del /q "%TMP_KEY%" 2>nul
del /q "%TMP_CNF%" 2>nul
echo.
pause
goto CHOOSE
