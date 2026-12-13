<#
    make_cert.ps1   v1.5
    统一自签代码签名证书生成入口（main 线：Windows 8.1 及以上 / 已装 PowerShell）

        1 = RSA 2048 + SHA1      输出 code_sha1.cer   / code_sha1.pfx
        2 = RSA 4096 + SHA256    输出 code_sha256.cer / code_sha256.pfx
        0 = 退出

    调试用可选参数：
        -Choice 1|2   跳过菜单直接生成
        -NoImport     只生成文件，不导入证书存储
        -NoElevate    不自动提权重启（调试用）
#>
[CmdletBinding()]
param(
    [ValidateSet('0','1','2')]
    [string]$Choice,
    [switch]$NoImport,
    [switch]$NoElevate,
    [switch]$Elevated
)

$ErrorActionPreference = "Stop"

$VER     = "1.5"
$PASS    = "123456"
$cwd     = $PSScriptRoot
$openssl = Join-Path $cwd "openssl.exe"

$Presets = @{
    '1' = [pscustomobject]@{
        Hash  = 'sha1'
        Bits  = 2048
        Days  = 18250
        CN    = 'MyRetroSHA1Sign'
        Tag   = 'sha1'
        Label = 'SHA1 / RSA 2048'
        Span  = '约 50 年'
        Note  = 'Windows 7 及更老系统优先选这一项'
    }
    '2' = [pscustomobject]@{
        Hash  = 'sha256'
        Bits  = 4096
        Days  = 36525
        CN    = 'MyModernSHA256Sign'
        Tag   = 'sha256'
        Label = 'SHA256 / RSA 4096'
        Span  = '约 100 年'
        Note  = 'Windows 8.1 / 10 / 11 首选'
    }
}

function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $pr = New-Object Security.Principal.WindowsPrincipal($id)
    return $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Show-Menu {
    Clear-Host
    Write-Host "=================================================="
    Write-Host "          自签代码签名证书生成  v$VER"
    Write-Host "=================================================="
    Write-Host ""
    foreach ($key in @('1','2')) {
        $p = $Presets[$key]
        $pfx = Join-Path $cwd "code_$($p.Tag).pfx"
        $state = if (Test-Path $pfx) { '已生成（重新生成会覆盖）' } else { '未生成' }
        Write-Host ("  [{0}] {1}" -f $key, $p.Label)
        Write-Host ("      有效期 {0} 天（{1}）  --  {2}" -f $p.Days, $p.Span, $p.Note)
        Write-Host ("      当前状态：{0}" -f $state)
        Write-Host ""
    }
    Write-Host "  [0] 退出"
    Write-Host ""
    Write-Host "=================================================="
}

function New-Cert {
    param([pscustomobject]$Preset)

    $tag  = $Preset.Tag
    $conf = Join-Path $cwd "tmp_$tag.cnf"
    $key  = Join-Path $cwd "tmp_$tag.key"
    $crt  = Join-Path $cwd ("code_{0}.cer" -f $tag)
    $pfx  = Join-Path $cwd ("code_{0}.pfx" -f $tag)

    $confText = @"
[req]
distinguished_name = dn
x509_extensions = v3_ext
prompt = no
[dn]
CN = $($Preset.CN)
[v3_ext]
basicConstraints = CA:FALSE
keyUsage = digitalSignature
extendedKeyUsage = codeSigning
"@
    Set-Content -LiteralPath $conf -Value $confText -Encoding Ascii

    try {
        Write-Host ""
        Write-Host ("[1/3] 生成 RSA {0} 位私钥并自签 {1} 证书 ..." -f $Preset.Bits, $Preset.Label)
        & $openssl req -x509 -nodes ("-" + $Preset.Hash) -days $Preset.Days `
            -newkey ("rsa:{0}" -f $Preset.Bits) -keyout $key -out $crt -config $conf
        if ($LASTEXITCODE -ne 0) { throw "OpenSSL 签发证书失败（返回码 $LASTEXITCODE）" }
        if (-not (Test-Path $crt)) { throw "没有生成证书文件：$crt" }

        Write-Host ""
        Write-Host ("[2/3] 打包为 code_{0}.pfx ..." -f $tag)
        & $openssl pkcs12 -export -in $crt -inkey $key -out $pfx -password ("pass:{0}" -f $PASS)
        if ($LASTEXITCODE -ne 0) { throw "OpenSSL 打包 PFX 失败（返回码 $LASTEXITCODE）" }
        if (-not (Test-Path $pfx)) { throw "没有生成 PFX 文件：$pfx" }

        Write-Host ""
        if ($NoImport) {
            Write-Host "[3/3] 已按参数要求跳过证书导入"
        }
        else {
            Write-Host "[3/3] 导入证书到【本机 -> 受信任的根证书颁发机构】..."
            try {
                Import-Certificate -FilePath $crt -CertStoreLocation "Cert:\LocalMachine\Root" | Out-Null
                Write-Host "[成功] 证书已导入根存储，签名后本机不再提示未知发布者"
            }
            catch {
                Write-Host "[失败] 证书导入失败：$($_.Exception.Message)"
                Write-Host "       证书文件已经生成，可以手动双击 $crt 导入，"
                Write-Host "       或者关掉窗口，右键 make_cert.bat 选【以管理员身份运行】再来一次。"
            }
        }

        $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($crt)
        Write-Host ""
        Write-Host "--------------------------------------------------"
        Write-Host ("  {0} 证书生成完成" -f $Preset.Label)
        Write-Host "--------------------------------------------------"
        Write-Host ("  证书指纹：{0}" -f $cert.Thumbprint)
        Write-Host ("  主  题  ：CN={0}" -f $Preset.CN)
        Write-Host ("  有效期  ：{0} 天（{1}）" -f $Preset.Days, $Preset.Span)
        Write-Host ""
        Write-Host "  输出文件："
        Write-Host ("    code_{0}.pfx  -- 签名用（含私钥，口令 {1}）" -f $tag, $PASS)
        Write-Host ("    code_{0}.cer  -- 公钥证书，可分发给别人导入" -f $tag)
        Write-Host ""
        Write-Host "  下一步：回到主目录，用对应签名脚本签名 EXE"
        Write-Host "--------------------------------------------------"
        return $true
    }
    finally {
        foreach ($tmp in @($conf, $key)) {
            if (Test-Path $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        }
    }
}

# ------------------------------ 主流程 ------------------------------
$Host.UI.RawUI.WindowTitle = "自签证书生成 v$VER"

if (-not (Test-Path $openssl)) {
    Write-Host "[错误] 当前目录找不到 openssl.exe"
    Write-Host "       请确认本脚本与 openssl.exe 在同一个文件夹里："
    Write-Host "       $cwd"
    Write-Host ""
    $null = Read-Host "按回车键退出"
    exit 1
}

$isAdmin = Test-Admin

# 非管理员时自己重新以管理员身份启动一次（避免在 bat 里拼引号）
if (-not $isAdmin -and -not $NoElevate -and -not $Elevated) {
    $argStr = '-NoProfile -ExecutionPolicy Bypass -File "' + $PSCommandPath + '"'
    if ($Choice) { $argStr += " -Choice $Choice" }
    if ($NoImport) { $argStr += ' -NoImport' }
    $argStr += ' -Elevated'
    try {
        Start-Process -FilePath "powershell.exe" -ArgumentList $argStr -Verb RunAs | Out-Null
        exit 0
    }
    catch {
        Write-Host "[提示] 提权被取消，将以普通权限继续（证书能生成，但需要手动导入）"
    }
}

if (-not $Choice) {
    while ($true) {
        Show-Menu
        if (-not $isAdmin) {
            Write-Host ""
            Write-Host "[提示] 当前不是管理员，证书能正常生成，但无法自动导入根存储。"
            Write-Host "       建议关掉窗口，右键 make_cert.bat 选【以管理员身份运行】。"
        }
        $raw = Read-Host "`n请输入序号 1 / 2 / 0 后回车"
        $raw = if ($null -eq $raw) { '' } else { $raw.Trim() }
        if ($raw -in @('0', '1', '2')) { $Choice = $raw; break }
        Write-Host "[提示] 只能输入 1、2 或 0，请重新输入 ..."
        Start-Sleep -Seconds 2
    }
}

if ($Choice -eq '0') { exit 0 }

if ($isAdmin) {
    Write-Host "[环境] 已获得管理员权限" -ForegroundColor Green
}
else {
    Write-Host "[环境] 普通权限，证书会生成，但请手动导入" -ForegroundColor Yellow
}

$ok = $false
try {
    $ok = New-Cert -Preset $Presets[$Choice]
}
catch {
    Write-Host ""
    Write-Host "[错误] 生成失败：$($_.Exception.Message)"
    Write-Host "       排查：磁盘是否可写、openssl.exe 是否完整（缺 dll 会直接闪退）"
}

Write-Host ""
$null = Read-Host "按回车键关闭窗口"
if ($ok) { exit 0 } else { exit 1 }
