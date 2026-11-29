# BlabberLLM

A lightweight, native GTK4 & Libadwaita LLM chat client, written in Rust. Designed to look and feel at home on Debian 13 and GNOME desktops while working with both cloud LLM providers and local open-weight models through Ollama. Fully supports Windows and macOS without any compromises, too.

Browse all versions on the [GitHub Releases](https://github.com/jankammerath/BlabberLLM/releases) page.

## Download & Install

BlabberLLM is available for Linux, Windows and macOS.

### Linux

![BlabberLLM on Debian 13](screenshots/blabberllm-linux.png)

[![Debian/Ubuntu x86_64 (.deb)](https://img.shields.io/badge/Download_.deb-x86__64-A81D33?style=for-the-badge&logo=debian&logoColor=white)](https://github.com/jankammerath/BlabberLLM/releases/latest/download/blabber-llm-amd64.deb)
[![Debian/Ubuntu ARM64 (.deb)](https://img.shields.io/badge/Download_.deb-ARM64-A81D33?style=for-the-badge&logo=debian&logoColor=white)](https://github.com/jankammerath/BlabberLLM/releases/latest/download/blabber-llm-arm64.deb)
<br />
[![Fedora/RPM x86_64 (.rpm)](https://img.shields.io/badge/Download_.rpm-x86__64-51A2DA?style=for-the-badge&logo=fedora&logoColor=white)](https://github.com/jankammerath/BlabberLLM/releases/latest/download/blabber-llm-x86_64.rpm)
[![Fedora/RPM ARM64 (.rpm)](https://img.shields.io/badge/Download_.rpm-ARM64-51A2DA?style=for-the-badge&logo=fedora&logoColor=white)](https://github.com/jankammerath/BlabberLLM/releases/latest/download/blabber-llm-aarch64.rpm)

#### Debian / Ubuntu (`.deb`)

```bash
# x86_64 (amd64)
curl -LO https://github.com/jankammerath/BlabberLLM/releases/latest/download/blabber-llm-amd64.deb
sudo apt install ./blabber-llm-amd64.deb

# ARM64 (arm64)
curl -LO https://github.com/jankammerath/BlabberLLM/releases/latest/download/blabber-llm-arm64.deb
sudo apt install ./blabber-llm-arm64.deb
```

#### Fedora / RHEL / openSUSE (`.rpm`)

```bash
# x86_64
curl -LO https://github.com/jankammerath/BlabberLLM/releases/latest/download/blabber-llm-x86_64.rpm
sudo dnf install ./blabber-llm-x86_64.rpm

# ARM64 (aarch64)
curl -LO https://github.com/jankammerath/BlabberLLM/releases/latest/download/blabber-llm-aarch64.rpm
sudo dnf install ./blabber-llm-aarch64.rpm
```

### macOS (`.dmg`)

![BlabberLLM on macOS](screenshots/blabberllm-macos.png)

[![macOS Apple Silicon (.dmg)](https://img.shields.io/badge/Download_macOS-Apple_Silicon_(.dmg)-000000?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/jankammerath/BlabberLLM/releases/latest/download/blabber-llm-macos-arm64.dmg)

1. Download `blabber-llm-macos-arm64.dmg`, open it, and drag **BlabberLLM** into **Applications**.
2. **Allowing the unsigned app (Gatekeeper):** Because BlabberLLM is not signed with an Apple Developer certificate or notarized, macOS may show *"BlabberLLM is damaged and can't be opened"* or *"cannot be opened because the developer cannot be verified"*. To allow it:
   - **Option A — Terminal (fastest):** Remove the quarantine flag once after copying the app to `/Applications`:
     ```bash
     xattr -cr /Applications/BlabberLLM.app
     ```
     Then open **BlabberLLM** normally from Applications or Spotlight.
   - **Option B — System Settings:** Attempt to open **BlabberLLM** once, dismiss the warning, then open **System Settings → Privacy & Security**, scroll down to the **Security** section, and click **Open Anyway**.

### Windows (`.msi` installer or `.zip` portable)

![BlabberLLM on Windows](screenshots/blabberllm-windows.png)

[![Windows x64 (.msi)](https://img.shields.io/badge/Download_Windows-x64_(.msi)-0078D6?style=for-the-badge&logo=windows&logoColor=white)](https://github.com/jankammerath/BlabberLLM/releases/latest/download/blabber-llm-windows-x64.msi)
[![Windows ARM64 (.msi)](https://img.shields.io/badge/Download_Windows-ARM64_(.msi)-0078D6?style=for-the-badge&logo=windows&logoColor=white)](https://github.com/jankammerath/BlabberLLM/releases/latest/download/blabber-llm-windows-arm64.msi)
<br />
[![Windows x64 (.zip)](https://img.shields.io/badge/Portable_Windows-x64_(.zip)-4B5563?style=for-the-badge&logo=windows&logoColor=white)](https://github.com/jankammerath/BlabberLLM/releases/latest/download/blabber-llm-windows-x64.zip)
[![Windows ARM64 (.zip)](https://img.shields.io/badge/Portable_Windows-ARM64_(.zip)-4B5563?style=for-the-badge&logo=windows&logoColor=white)](https://github.com/jankammerath/BlabberLLM/releases/latest/download/blabber-llm-windows-arm64.zip)

- **Installer (`.msi`):** Download `blabber-llm-windows-x64.msi` (Intel/AMD) or `blabber-llm-windows-arm64.msi` (ARM64) and double-click it to install BlabberLLM to `Program Files\BlabberLLM` with a Start Menu shortcut.
- **Portable (`.zip`):** Download `blabber-llm-windows-x64.zip` or `blabber-llm-windows-arm64.zip`, extract it, and run `blabber-llm.exe`.
- **Allowing the unsigned app (Windows SmartScreen):** Because the installer and executable are not code-signed, **Microsoft Defender SmartScreen** may show *"Windows protected your PC"*:
  1. Click **More info** in the SmartScreen dialog.
  2. Click **Run anyway** to proceed with installation or launch.
  3. *(Optional for `.zip` downloads)* Before extracting, you can right-click the downloaded `.zip` file → **Properties** → check **Unblock** → **Apply** (or run `Unblock-File .\blabber-llm-windows-*.zip` in PowerShell) so Windows does not prompt on every extracted file.

## Features

- **Cross-Platform Native GTK4 & Libadwaita UI**: Built with GTK4 and Libadwaita (`OverlaySplitView`, `AlertDialog`, responsive breakpoints) running natively on **Linux (GNOME)**, **macOS** (with native CoreText `.AppleSystemUIFont` font smoothing), and **Windows** (x64 & ARM64).
- **Appearance Modes**: Switch between **System**, **Light**, and **Dark** color schemes live in Settings.
- **Multi-Provider & Multi-Account Support**: Configure endpoints and API keys for **Claude**, **Gemini**, **Grok**, **OpenAI**, **OpenRouter**, and **Ollama** — including multiple named accounts per provider (e.g., personal and work accounts).
- **Reusable Agents**: Define custom agents with their own system prompts, default provider/model, and shell tool settings.
- **Live Model Discovery & Memory**: Automatically fetches available models from configured providers into a searchable model selector inside the prompt composer. Configure a default provider/model in Settings for new chats, while each chat remembers its own last-used provider and model.
- **Streaming Markdown Output**: Real-time token streaming with cancellation (`Stop`), full-response text selection, one-click copy, headings, lists, native GTK4 tables, blockquotes, inline formatting, code blocks, and elapsed execution time (`Worked for …`).
- **Optional Cross-Platform Shell Tool with Granular Permissions**:
  - Enable or disable local command execution in Settings (`bash` on Linux & macOS, `PowerShell` on Windows).
  - Automatically informs the assistant of the host OS (`Linux`, `macOS`, or `Windows`), architecture, and active shell so it generates native commands.
  - Configurable approval policy: **Always ask**, **Only ask when dangerous**, or **Never ask**, with dangerous-command detection for both Unix/bash and Windows/PowerShell commands.
  - Optional **Allow Elevated Commands (`sudo`)** toggle that authorizes administrator actions through the OS's native elevation prompt — PolicyKit (`pkexec`) on Linux, macOS Administrator prompt (`osascript`), and Windows UAC (`Run as Administrator`).
  - Executed commands and their expandable outputs are persisted in chat history across restarts and replayed into conversation context for follow-up turns.
- **Collapsible Chat History Sidebar**: Switch between or delete previous conversations, with automatic responsive collapsing on narrow windows.

## Building from Source

### Dependencies (Debian 13 / GNOME)

```bash
sudo apt install build-essential pkg-config libgtk-4-dev libadwaita-1-dev
```

You also need Rust **1.85+** (via [rustup](https://rustup.rs) or your distribution packages).

### Build & Launch

```bash
cargo run --release
```

Run the test suite:

```bash
cargo test
```

### Updating the Version & Publishing a Release

```bash
./scripts/bump-version.sh 0.2.0
git add Cargo.toml Cargo.lock
git commit -m "Release v0.2.0"
git tag v0.2.0
git push origin master --tags
```

Pushing a `v*` tag triggers the GitHub Actions pipeline (`.github/workflows/release.yml`), which runs tests, builds packages for Linux (`.deb` and `.rpm` for `x86_64` and `arm64`), macOS (`.dmg` for Apple Silicon), and Windows (`.msi` installer and portable `.zip` for `x64` and `arm64`), and publishes a GitHub Release with all packages attached.

## Keyboard Shortcuts

| Linux / Windows | macOS | Action |
| --- | --- | --- |
| `Enter` | `Return` | Send message |
| `Shift+Enter` | `Shift+Return` | Insert newline |
| `Ctrl+N` | `Cmd+N` | Start a new chat |
| `Ctrl+,` | `Cmd+,` | Open Settings |
| `F9` | `F9` | Toggle chat history sidebar |
| `Esc` | `Esc` | Close Settings window |
| `Ctrl+Q` | `Cmd+Q` | Quit |

## Configuration & Data Storage

BlabberLLM uses `GLib::KeyFile` and platform-appropriate user directories for simple, inspectable local files:

- **Linux**: `~/.config/blabber-llm/settings.conf` (or `$XDG_CONFIG_HOME`, saved with `0600` permissions) and `~/.local/share/blabber-llm/chats/` (or `$XDG_DATA_HOME`).
- **macOS**: `~/.config/blabber-llm/settings.conf` (saved with `0600` permissions) and `~/.local/share/blabber-llm/chats/`.
- **Windows**: `%LOCALAPPDATA%\blabber-llm\settings.conf` and `%LOCALAPPDATA%\blabber-llm\chats\`.

## Architecture

- `src/main.rs` — Application bootstrap, macOS font tuning, CSS loading, and keyboard accelerators.
- `src/settings.rs` — Provider accounts, agents, appearance mode, default model, and shell/sudo tool configuration persistence.
- `src/chats.rs` — Conversation, message, duration, and tool-call history persistence.
- `src/llm.rs` — Streaming HTTP client (`ureq` with `rustls`) and multi-turn tool-use loop for Claude, Gemini, Grok, OpenAI, OpenRouter, and Ollama.
- `src/tools.rs` — Cross-platform shell command execution (`bash` + `pkexec` on Linux, `bash` + `osascript` on macOS, `PowerShell` + UAC on Windows) and dangerous-command classifier.
- `src/ui/` — GTK4/Libadwaita UI modules (`window.rs`, `sidebar.rs`, `settings_dialog.rs`, `message.rs`, `markdown.rs`).
- `packaging/` & `scripts/` — Desktop entry, icons (`.png`, `.ico`), WiX MSI manifest, version bump script, and Linux/macOS/Windows packaging scripts.
