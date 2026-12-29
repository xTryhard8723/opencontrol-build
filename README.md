# opencontrol-build

A Windows x86_64 build of [OpenControl](https://github.com/JoshuaALawrence/OpenControl), a Rust
Model Context Protocol (MCP) server that lets an AI see and control a Windows desktop through
UI Automation, screenshots and the built-in Windows OCR.

OpenControl is written by Joshua Lawrence and licensed under the GNU Affero General Public
License v3.0 or later. This repository only redistributes a build of it; see [LICENSE](LICENSE)
and [NOTICE](NOTICE). It is not affiliated with or endorsed by the upstream author.

## Download

Latest release (configurable cancel key, default **End**; cancel only on a physical key press): https://github.com/xTryhard8723/opencontrol-build/releases/tag/v0.2.0-physical-cancel-80189ad

| Asset | What it is |
| --- | --- |
| `OpenControl.exe` | The MCP server (single executable, about 4.9 MB) |
| `SHA256SUMS.txt` | SHA-256 checksum of `OpenControl.exe` |

```
SHA256  OpenControl.exe
79e72c335387aa4d0e37e9a018cbd12f8903fd7ca4f5b079a86e00382a6f1b8a
```

Earlier releases: [v0.2.0-cancelkey-80189ad](https://github.com/xTryhard8723/opencontrol-build/releases/tag/v0.2.0-cancelkey-80189ad) has the configurable cancel key but can still cancel itself when OpenControl presses the cancel key (for example Delete). [v0.2.0-80189ad](https://github.com/xTryhard8723/opencontrol-build/releases/tag/v0.2.0-80189ad) is the same build without the cancel-key change, so its panic key is still Escape.

## Previous release contents (v0.2.0-80189ad)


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
git apply ../cancel-key.patch
git apply ../physical-cancel.patch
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

The second change is [cancel-key.patch](cancel-key.patch), which makes the cancel (panic) key
configurable with **End** as the default instead of upstream's fixed Escape. It touches
`src/interrupt.rs`, `src/input/mod.rs` and `src/main.rs`; see [Cancel key](#cancel-key).
[opencontrol-cancel-key.patch](opencontrol-cancel-key.patch) contains both changes in one file.

The third change is [physical-cancel.patch](physical-cancel.patch): the cancel key counts only
when physically pressed, never when OpenControl injects it (see
[Only a physical key press cancels](#only-a-physical-key-press-cancels)).
[opencontrol-physical-cancel.patch](opencontrol-physical-cancel.patch) contains all three changes
in one file.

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
6. Pressing the physical **cancel key** stops the agent. In this build the default is **End** (upstream used Escape); see [Cancel key](#cancel-key) to change it.
7. Optional: hide chosen apps from the AI with `OPENCONTROL_BLOCK_EXE` / `OPENCONTROL_BLOCK_TITLE`
   or `%APPDATA%\OpenControl\blocklist.json`, and shorten the tool list with `OPENCONTROL_TOOLS`
   (see the upstream README).

## Cancel key

Upstream OpenControl stops the current action when the user presses the physical **Escape** key.
Because Escape is pressed often during normal work, this build makes that key configurable, and
the default is **End**.

The key is chosen once, when OpenControl starts, in this order:

1. The environment variable `OPENCONTROL_CANCEL_KEY`, if it is set and not empty.
2. Otherwise the first non-empty line of a file named `cancel-key.txt` in the same folder as
   `OpenControl.exe`.
3. Otherwise **End**.

Names are case-insensitive and are the key names OpenControl already accepts for key presses, for example:

| Name | Key |
| --- | --- |
| `End` | End (default) |
| `Escape` or `Esc` | Escape (upstream behavior) |
| `Pause` or `Break` | Pause/Break |
| `Home`, `Insert`, `Delete`, `PageUp`, `PageDown` | navigation keys |
| `F1` ... `F24` | function keys, e.g. `F12` |
| `ScrollLock`, `PrintScreen`, `CapsLock`, `NumLock` | lock / system keys |
| a single letter or digit, e.g. `q` | that key |

An unknown name is logged to stderr and End is used. On startup OpenControl writes the chosen key
to stderr, for example `opencontrol: cancel key is End (default)`. Restart the MCP client after
changing the setting.

### Only a physical key press cancels

The cancel key counts only when a person physically presses it. Keys that OpenControl itself
sends (for example when the agent presses Delete and Delete is the cancel key) never cancel.

- OpenControl listens for keyboard raw input. A raw-input cancel press counts only if it comes
  from a keyboard device, does not carry OpenControl's own input tag, and does not arrive while
  OpenControl is injecting input or within 1 second after it.
- The polling fallback (`GetAsyncKeyState`) cannot tell a physical key from an injected one, so it
  is used only when the raw-input listener is unavailable. Even then it ignores the cancel key
  while OpenControl is injecting input (whole actions, including held keys and pauses between
  events) and for 1 second afterwards.
- Side effect: a physical cancel press made while OpenControl is injecting input, or within
  1 second after it, can be ignored. Press the key again once the action is over.
- For diagnosis, stderr shows `cancel key pressed (physical key, raw input)` or
  `cancel key press ignored because OpenControl was injecting input`.

Notes:
- Use a single key, not a combination such as `ctrl+end`.
- The End key on the numeric keypad sends the same End key code when Num Lock is off.
- Choose a key you do not press often, otherwise the agent gets stopped by accident.

Example for OpenCode v2, keeping End explicitly:

```json
{
  "mcp": {
    "servers": {
      "opencontrol": {
        "type": "local",
        "command": ["C:\\Users\\<you>\\tools\\opencontrol\\OpenControl.exe"],
        "environment": {
          "OPENCONTROL_CANCEL_KEY": "End"
        }
      }
    }
  }
}
```

To go back to Escape, set `"OPENCONTROL_CANCEL_KEY": "Escape"`, or write `Escape` into
`cancel-key.txt` next to the exe.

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

- `file`: `PE32+ executable for MS Windows 6.00 (console), x86-64`. The icon and version resources are embedded.
- Under Wine 10.0 on Linux, the server answered an MCP `initialize` request (protocol 2025-06-18)
  and `tools/list` returned 56 tools. The startup log showed `cancel key is End (default)`, and
  `cancel key is Delete (OPENCONTROL_CANCEL_KEY)` with `OPENCONTROL_CANCEL_KEY=Delete`.
- The crate's unit tests were compiled for Windows and run under Wine: 118 passed. The new test
  `cancel_is_ignored_while_opencontrol_injects_input_and_shortly_after` passed, as did the other
  cancel-key tests. Three `system::sys` process tests failed under Wine; they test child-process
  handling, not input.
- Cancel-key selection (default End, environment variable, `cancel-key.txt`, unknown names) was
  checked under Wine for the previous release.
- Not tested: real Windows, actually pressing the cancel key, OpenControl injecting the cancel key
  on real Windows, UI Automation, screen capture, OCR, and connecting from OpenCode.
