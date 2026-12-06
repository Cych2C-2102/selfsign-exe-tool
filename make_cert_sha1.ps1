# make_cert_sha1.ps1
# OpenSSL 生成 SHA1 Authenticode 自签证书，Win7复古兼容
# RSA 2048，有效期50年，所有临时文件带_sha1后缀防止覆盖
$ErrorActionPreference = "Stop"
$PWD_STR = "123456"
$subj = "/CN=MyRetroSHA1Sign"
$days = 18250
$rsa_bits = 2048

$cwd = $PSScriptRoot
$conf = Join-Path $cwd "tmp_sha1.cnf"
$key = Join-Path $cwd "tmp_sha1.key"
$crt = Join-Path $cwd "code_sha1.cer"
$pfx = Join-Path $cwd "code_sha1.pfx"

# 生成临时openssl配置，带代码签名扩展
@"
[req]
distinguished_name = dn
x509_extensions = v3_ext
prompt = no
[dn]
CN = MyRetroSHA1Sign
[v3_ext]
basicConstraints = CA:FALSE
keyUsage = digitalSignature
extendedKeyUsage = codeSigning
"@ | Out-File $conf -Encoding ASCII

try{
    Write-Host "正在调用 OpenSSL 生成 SHA1 RSA2048 证书..."
    & .\openssl.exe req -x509 -nodes -sha1 -days $days -newkey rsa:$rsa_bits `
        -keyout $key -out $crt -config $conf

    Write-Host "打包为 code_sha1.pfx ..."
    & .\openssl.exe pkcs12 -export -in $crt -inkey $key -out $pfx -password pass:$PWD_STR

    Write-Host "导入证书到【本机 - 受信任的根证书颁发机构】"
    Import-Certificate -FilePath $crt -CertStoreLocation "Cert:\LocalMachine\Root"

    $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($crt)
    Write-Host "----------------------------------------"
    Write-Host "SHA1 证书生成完成"
    Write-Host "证书指纹：$($cert.Thumbprint)"
    Write-Host "输出文件："
    Write-Host "  code_sha1.pfx  -- osslsigncode签名用"
    Write-Host "  code_sha1.cer  -- 公钥证书"
}
catch{
    Write-Host " 执行失败：$_"
    Write-Host "详细信息：$($_.Exception.Message)"
}
finally{
    # 清理临时文件（现在是 tmp_sha1 开头，不会碰你别的文件）
    if(Test-Path $conf){ Remove-Item $conf -Force -ErrorAction SilentlyContinue }
    if(Test-Path $key){ Remove-Item $key -Force -ErrorAction SilentlyContinue }
    Write-Host "`n按任意键关闭窗口"
    pause
}
