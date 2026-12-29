# opencontrol-build

A Windows x86_64 build of [OpenControl](https://github.com/JoshuaALawrence/OpenControl), a Rust
Model Context Protocol (MCP) server that lets an AI see and control a Windows desktop through
UI Automation, screenshots and the built-in Windows OCR.

OpenControl is written by Joshua Lawrence and licensed under the GNU Affero General Public
License v3.0 or later. This repository only redistributes a build of it; see [LICENSE](LICENSE)
and [NOTICE](NOTICE). It is not affiliated with or endorsed by the upstream author.

## Download

Release: https://github.com/xTryhard8723/opencontrol-build/releases/tag/v0.2.0-80189ad

| Asset | What it is |
| --- | --- |
| `OpenControl.exe` | The MCP server (single executable, about 4.9 MB) |
| `OpenControl-src-80189ad-patched.tar.gz` | Complete corresponding source (upstream commit + the build.rs patch) |
| `SHA256SUMS.txt` | SHA-256 checksums of the assets |

```
SHA256  OpenControl.exe
918d54e30377c0b3c94df74f10d332a62ac802265a86eef4f758a16cf29d5e62
```

Check it in PowerShell with:

```powershell
Get-FileHash .\OpenControl.exe -Algorithm SHA256
```

## Upstream version

| | |
| --- | --- |
| Upstream | https://github.com/JoshuaALawrence/OpenControl |
| Branch | `main` |
| Commit | `80189ad9b65789b0f305c30baf434ea369b4cb9a` (2026-12-27 02:19:40 -06:00, "fix: switch windows while another app holds the foreground") |
| Version | 0.2.0 (`Cargo.toml`, same commit as the upstream `v0.2.0` tag) |
| License | AGPL-3.0-or-later |

Upstream publishes its own prebuilt Windows binary:
[OpenControl v0.2.0 / OpenControl.exe](https://github.com/JoshuaALawrence/OpenControl/releases/download/v0.2.0/OpenControl.exe)
(SHA-256 `aedb18412f5c3401f48731dd618afbdea91821e9ce09ac3211f24fc0eca62085`), and an earlier
[v0.1.0](https://github.com/JoshuaALawrence/OpenControl/releases/tag/v0.1.0).
This repository exists to provide a build made from source on a Linux machine.

## How it was built

Cross-compiled on Debian 13 x86_64 Linux with the MSVC ABI (no Wine or Windows involved in the build):

| Tool | Version |
| --- | --- |
| Target | `x86_64-pc-windows-msvc` |
| rustc | 1.101.0 (4fe83d837 2026-12-22), installed with rustup into `~/.cargo` / `~/.rustup` |
| cargo | 1.101.0 (6b5fa4792 2026-12-16) |
| cargo-xwin | 0.25.0 (downloads the Microsoft CRT and Windows SDK headers/libs into `~/.cache/cargo-xwin`) |
| Linker / resource compiler | LLVM `lld-link`, `llvm-lib`, `llvm-rc` 19.1.7 (Debian packages `lld` and `llvm`) |

Steps (also in [build.sh](build.sh)):

```bash
sudo apt-get install -y lld llvm          # lld-link, llvm-lib, llvm-rc
curl -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path --profile minimal
. "$HOME/.cargo/env"
rustup target add x86_64-pc-windows-msvc
cargo install --locked cargo-xwin

git clone https://github.com/JoshuaALawrence/OpenControl
cd OpenControl
git checkout 80189ad9b65789b0f305c30baf434ea369b4cb9a
git apply ../build.rs.patch
cargo xwin build --release --locked --target x86_64-pc-windows-msvc
# result: target/x86_64-pc-windows-msvc/release/OpenControl.exe
```

### Source change

One line of `build.rs` was changed ([build.rs.patch](build.rs.patch)). Upstream guards embedding
the icon and version information with `#[cfg(target_os = "windows")]`. A Cargo build script is
compiled for the machine doing the build, so on Linux that condition is false and the first
cross-compiled `.exe` came out without its icon and version resource. The patch checks the
`CARGO_CFG_TARGET_OS` environment variable (the target) instead. No program logic changed.
After the patch, the `.rsrc` section of this build is byte-for-byte identical to the one in
upstream's own `v0.2.0` release binary.

The release profile is upstream's (`opt-level = "s"`, LTO, one codegen unit, stripped).

## Windows usage (no admin rights needed)

1. Download `OpenControl.exe` and put it somewhere in your user profile, for example
   `%USERPROFILE%\tools\opencontrol\OpenControl.exe`. No installer and no admin rights are needed.
2. The binary is not code-signed, so Windows SmartScreen or your browser may warn about it.
   If the file is marked as downloaded, unblock it (only if you trust the source):
   right-click the file, **Properties**, tick **Unblock**, **OK**. Or in PowerShell:
   ```powershell
   Unblock-File "$env:USERPROFILE\tools\opencontrol\OpenControl.exe"
   ```
3. OpenControl is a stdio MCP server: it takes no command-line arguments and speaks MCP over
   standard input/output. Start it from an MCP client, not by double-clicking it.
4. OCR uses `Windows.Media.Ocr`, which is part of Windows 10/11. No OCR models or extra files
   need to be shipped; recognition uses the OCR language packs installed in Windows
   (Settings > Time & language). The executable imports only Windows system DLLs plus
   `VCRUNTIME140.dll` (the Visual C++ runtime, normally already present on Windows 10/11),
   the same as upstream's own release binary.
5. Windows does not let a normal-privilege process send input to windows of programs running
   as administrator. Controlling such an elevated window would require running the MCP client
   elevated too; everything else works without admin rights.
6. Pressing the physical **Escape** key stops the agent (upstream feature).
7. Optional: hide chosen apps from the AI with `OPENCONTROL_BLOCK_EXE` / `OPENCONTROL_BLOCK_TITLE`
   or `%APPDATA%\OpenControl\blocklist.json`, and shorten the tool list with `OPENCONTROL_TOOLS`
   (see the upstream README).

## OpenCode v2 configuration

Add this to `%USERPROFILE%\.config\opencode\opencode.json` (adjust the user name and path):

```json
{
  "mcp": {
    "servers": {
      "opencontrol": {
        "type": "local",
        "command": ["C:\\Users\\<you>\\tools\\opencontrol\\OpenControl.exe"]
      }
    }
  }
}
```

No arguments are needed. Optional environment variables go under `"environment"`, for example:

```json
{
  "mcp": {
    "servers": {
      "opencontrol": {
        "type": "local",
        "command": ["C:\\Users\\<you>\\tools\\opencontrol\\OpenControl.exe"],
        "environment": {
          "OPENCONTROL_BLOCK_EXE": "KeePass.exe; Bitwarden.exe"
        }
      }
    }
  }
}
```

Set `"disabled": true` to turn the server off without removing it.

## What was tested

- `file`: `PE32+ executable for MS Windows 6.00 (console), x86-64`.
- Under Wine 10.0 on Linux, the server answered an MCP `initialize` request
  (protocol 2025-06-18) and `tools/list` returned 56 tools, the same as upstream's own
  `v0.2.0` binary run the same way.
- Not tested: real Windows, UI Automation, screen capture, OCR, and connecting from OpenCode
  on a corporate PC.
