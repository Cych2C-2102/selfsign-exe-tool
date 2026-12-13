这是中文部分。Scroll down if you want to see the English version.
# Windows 自签代码签名工具集

一套用于本地生成自签证书、对 EXE 做 Authenticode 签名的脚本工具，兼顾 Win7 与新版 Windows 测试。

## 功能简介

本工具集可以：
1. 使用 OpenSSL 生成自签代码签名证书，支持配置 50 年 / 100 年有效期；区分 SHA1（复古兼容）、SHA256 两种证书。
2. 证书生成只留一个入口：`make_cert.bat` 菜单输入 1 / 2，自动提权、自动生成 pfx 与 cer。
3. 提供独立签名脚本：单独 SHA1 签名、单独 SHA256 签名、双签名脚本。
4. 附带 `test.test.exe`，是简易 a+b 测试程序，用来快速验证整套签名流程是否正常。
5. 单独提供 `Win7` 目录：适配 Win7 环境的证书生成、导入脚本，规避高版本 PowerShell 语法问题。

> 原理说明
> 自签证书仅用于内部测试。需要把证书导入【受信任的根证书颁发机构】，系统才会信任这份签名；如果不导入，Windows 仍然会提示发布者未知。
> 签名依靠微软 `signtool.exe`，本仓库不附带该程序，需要自行准备。
> OpenSSL 仅作为独立外部程序被脚本调用，不存在协议传染。

## 使用流程

### 1. 准备 signtool.exe
`signtool.exe` 属于 Windows SDK 的组件，官方获取方式：
- 下载 Windows SDK 安装包，安装时勾选「Windows SDK Signing Tools」，安装后在 SDK 的 bin 目录提取 signtool.exe。
- 官方文档参考：https://learn.microsoft.com/zh-cn/windows/win32/seccrypto/signtool
- 将 `signtool.exe` 放到本目录，脚本才能正常调用。注意不要额外提取 manifest 否则将会出现错误。  
- signtool.exe 推荐获取页面：
- Windows SDK 官方存档页：https://developer.microsoft.com/zh-CN/windows/downloads/sdk-archive/
- 选择：Windows 10 SDK（10.0.17763.7010），运行安装程序，仅勾选【Windows SDK Signing Tools】，提取 signtool.exe，兼容性更好。 
- 直接下载引导链接（直链）：https://go.microsoft.com/fwlink/?linkid=2331960

### 2. 证书生成（现代 Windows：Win10 / Win11）
v1.5 起两套证书合并成一个入口：双击 `make_cert.bat`（实际执行 `make_cert.ps1`），在菜单里输入序号即可，非管理员会自动弹 UAC 申请提权。
- 输入 `1`：RSA 2048 + SHA1，有效期 50 年，输出 `code_sha1.pfx` / `code_sha1.cer`，适配 Win7 等老系统。
- 输入 `2`：RSA 4096 + SHA256，有效期 100 年，输出 `code_sha256.pfx` / `code_sha256.cer`，新项目更安全。
- 输入 `0`：退出。输入其它字符会提示重输，不会闪退。
- 生成后自动导入【受信任的根证书颁发机构】；导入失败时按提示手动双击 `.cer` 导入。
- 生成产物：`.pfx`（带私钥，签名用）、`.cer`（公钥，给其他机器导入信任）。

### 3. Win7 用户专用流程
不要直接运行根目录的 ps1（Win7 的 PowerShell 版本低，语法不兼容）：
- 进入 `Win7` 文件夹，运行 `make_cert.bat`，同样在菜单里选 `1`（SHA1）或 `2`（SHA256）。
- 脚本内部就是 OpenSSL 纯批处理调用，不依赖 PowerShell。
- 证书生成后，右键以管理员身份运行 `install_root.bat`，一键导入【受信任的根证书颁发机构】。
- 导入完成之后，再使用签名脚本对 EXE 签名。

### 4. 执行签名
- `sign_sha1_only.bat`：仅 SHA1 签名，适合老系统兼容测试。
- `sign_sha256_only.bat`：仅 SHA256 签名。
- `Sign_double.bat`：双签名流程（SHA1 主签 + SHA256 追加），对外发版用这个。
- `sign_sha256_primary.bat`：反向顺序实验（SHA256 主签 + SHA1 追加裸签），仅用于验证结论，不要用于发版。
- 使用方式：可以直接把 EXE 文件拖拽到 bat 上；脚本也支持自动扫描当前目录 exe。
- 可以先用 `test.test.exe` 测试，确认签名、时间戳是否正常。

### 5. 信任证书（重要）
签名只是嵌入数字信息；想要系统不告警，必须把 `.cer` 公钥证书导入到「受信任的根证书颁发机构」。

> 警告：自签证书没有公共 CA 背书，发给外人使用时，对方不导入证书就会提示风险，不适合正式对外分发软件。

## 目录说明
```

├── README.md
├── LICENSE
├── openssl/
├── Win7/
├── openssl.exe
├── libcrypto-1_1-x64.dll
├── libssl-1_1-x64.dll
├── *.bat
├── *.ps1
└── test.test.exe

```
## 许可声明
- 本仓库由本人编写的全部批处理、PowerShell 脚本：采用 MIT License。
- 本包附带 OpenSSL 1.1.1w：遵循 OpenSSL License、SSLeay License 双重许可，许可文件位于 `openssl/` 文件夹。
  > 致谢：This product includes software developed by the OpenSSL Project for use in the OpenSSL Toolkit (http://www.openssl.org/).
  > 本产品包含由 Eric Young 编写的密码学软件。
- `signtool.exe` 是微软产品，使用时遵守微软对应的许可协议。
- `test.test.exe` 属于本项目测试示例，跟随 MIT 许可。

## 风险提示
- 本项目面向学习、虚拟机测试、内部实验，不是商用代码签名方案。
- SHA1 代码签名在新版 Windows 存在限制，仅用于复古兼容性测试。
- v1.5 实测结论：SHA1 不能当追加层。signtool 的 `/as` 不允许配 `/t`，而 SHA1 配 RFC3161 时间戳会被直接拒绝（`0x80096005`），所以「SHA256 主签 + SHA1 追加」产不出发版可用的双签名包；何况 Win7 只读取第一层签名。双签名固定用 `Sign_double.bat`（SHA1 主 + SHA256 追加）。
- 时间戳服务器有可能网络连通失败，签名前请确认网络通畅。

This is English part . 如果你想看中文，请往上翻。 
#  Windows Self-Signed Code Signing Toolkit

A set of scripts for locally generating self-signed certificates and applying Authenticode signatures to EXE files, compatible with testing on Windows 7 and newer Windows versions.

## Features

This toolkit can:

1. Generate self-signed code-signing certificates using OpenSSL, configurable for 50-year / 100-year validity periods; separate SHA1 (legacy compatibility) and SHA256 certificates.
2. A single certificate entry point: `make_cert.bat` with a 1 / 2 menu, auto-elevating and outputting `.pfx` and `.cer` automatically.
3. Offer independent signing scripts: SHA1-only signing, SHA256-only signing, and dual-signing scripts.
4. Include `test.test.exe`, a simple a+b test program for quickly verifying the full signing workflow.
5. Provide a separate `Win7` folder: certificate generation and import scripts tailored for Windows 7, avoiding incompatible syntax from newer PowerShell versions.

> 
> Notes
> Self-signed certificates are for internal testing only. The certificate must be imported into **Trusted Root Certification Authorities** for Windows to trust the signature; without this step, Windows will still show an unknown publisher warning.
> Signing relies on Microsoft `signtool.exe`, which is not included in this repository and must be prepared separately.
> OpenSSL is invoked as an independent external program; there is no license contagion.

## Usage Guide

### 1. Prepare signtool.exe

`signtool.exe` is a component of the Windows SDK. Official acquisition methods:

 - Download the Windows SDK installer. During installation, select only **Windows SDK Signing Tools**, then extract `signtool.exe` from the SDK bin directory after installation.
 - Official documentation: https://learn.microsoft.com/en-us/windows/win32/seccrypto/signtool
 - Place `signtool.exe` in this directory so the scripts can call it. Do not extract its manifest file, otherwise errors may occur.
 - Recommended source for `signtool.exe`:
  - Windows SDK archive page: https://developer.microsoft.com/en-us/windows/downloads/sdk-archive/
  - Select: Windows 10 SDK (10.0.17763.7010). Run the installer, select only **Windows SDK Signing Tools**, then extract `signtool.exe` for better compatibility.
  - Direct installer link: https://go.microsoft.com/fwlink/?linkid=2331960

### 2. Certificate Generation (Modern Windows: Win10 / Win11)

Since v1.5 both certificates share one entry point: double-click `make_cert.bat` (which runs `make_cert.ps1`) and pick a number from the menu. It requests UAC elevation automatically when needed.

- Enter `1`: RSA 2048 + SHA1, 50-year validity, outputs `code_sha1.pfx` / `code_sha1.cer`, for legacy systems such as Windows 7.
- Enter `2`: RSA 4096 + SHA256, 100-year validity, outputs `code_sha256.pfx` / `code_sha256.cer`, stronger for new projects.
- Enter `0`: exit. Any other input is rejected with a retry prompt instead of crashing.
- The certificate is imported into **Trusted Root Certification Authorities** automatically; if import fails, follow the on-screen hint and double-click the `.cer` file manually.
- Output files: `.pfx` (contains private key, used for signing), `.cer` (public key, to be imported for trust on other machines).

### 3. Dedicated Workflow for Windows 7 Users

Do not run the PowerShell scripts in the root directory directly (PowerShell on Windows 7 is old and incompatible with the syntax):

- Enter the `Win7` folder and run `make_cert.bat`, then pick `1` (SHA1) or `2` (SHA256) in the menu.
- The script is pure batch calling OpenSSL, so it does not depend on PowerShell.
- After generation, run `install_root.bat` as administrator to import the certificate into **Trusted Root Certification Authorities**.
- After importing the certificate, use the signing scripts to sign your EXE files.

### 4. Perform Signature

- `sign_sha1_only.bat`: SHA1-only signature, for legacy compatibility testing.
- `sign_sha256_only.bat`: SHA256-only signature.
- `Sign_double.bat`: Dual-signing workflow (SHA1 primary + SHA256 appended) — use this for releases.
- `sign_sha256_primary.bat`: Reverse-order experiment (SHA256 primary + untimestamped SHA1 appended). Verification only, not for releases.
- Usage: Drag and drop an EXE file onto the batch file; the script can also automatically scan for EXE files in the current directory.
- You may first test with `test.test.exe` to verify the signature and timestamp work correctly.

### 5. Trust the Certificate (Important)

A signature only embeds digital information. To suppress Windows warnings, the `.cer` public certificate must be imported into **Trusted Root Certification Authorities**.

> 
> Warning: Self-signed certificates have no backing from a public CA. If you share your program with others, they will receive risk warnings unless they import your certificate. This is not suitable for formally distributing public software.

## Directory Structure

```
├── README.md
├── LICENSE
├── openssl/
├── Win7/
├── openssl.exe
├── libcrypto-1_1-x64.dll
├── libssl-1_1-x64.dll
├── *.bat
├── *.ps1
└── test.test.exe
```

## License

- All batch and PowerShell scripts written for this repository are released under the MIT License.
- This package includes OpenSSL 1.1.1w, licensed under the OpenSSL License and SSLeay License. License files are located inside the `openssl/` folder.
> 
> Acknowledgement: This product includes software developed by the OpenSSL Project for use in the OpenSSL Toolkit ([http://www.openssl.org/](http://www.openssl.org/)).
> This product includes cryptographic software written by Eric Young.
- `signtool.exe` is a Microsoft product and must be used in accordance with Microsoft’s corresponding license terms.
- `test.test.exe` is a test example for this project and follows the MIT License.

## Risk Notice

- This project is intended for learning, virtual machine testing and internal experiments only. It is not a commercial code-signing solution.
- SHA1 code signatures are restricted on newer Windows versions and are only provided for retro-compatibility testing.
- Timestamp servers may fail to connect due to network issues. Confirm your network connectivity before signing.
- v1.5 measured result: SHA1 cannot serve as the appended layer. Signtool's `/as` rejects `/t`, and SHA1 with an RFC3161 timestamp is refused (`0x80096005`), so "SHA256 primary + SHA1 appended" cannot produce a releasable dual-signed file. Windows 7 also reads only the first signature layer. Keep using `Sign_double.bat` (SHA1 primary + SHA256 appended) for releases.