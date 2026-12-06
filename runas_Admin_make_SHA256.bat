@echo off
chcp 65001 >nul
cd /d "%~dp0"
powershell -Command "Start-Process powershell -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File ""%~dp0make_cert_sha256.ps1""' -Verb RunAs"
exit
