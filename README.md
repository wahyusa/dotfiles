# Dotfiles

## I use Windows BTW

Personal Windows development environment centered on **MSYS2 UCRT64 Zsh** as the unified shell across **Windows Terminal (`wt.exe`)**, **Visual Studio Code** (interactive terminals, tasks, and extensions), and **Google Antigravity**.

---

## Architecture Overview

| Layer | Tooling | Purpose |
| :--- | :--- | :--- |
| **Shell & Unix Environment** | **MSYS2 (`UCRT64`) + Zsh** | Primary POSIX shell (`C:\msys64\usr\bin\zsh.exe`, `$HOME` at `C:\msys64\home\<user>` / `/home/<user>`). |
| **Modern CLI Replacements** | **UCRT64 Native Packages** | `eza` (`ls`), `bat` (`cat`), `fd` (`find`), `ripgrep` (`grep`), `yazi`, `bottom` (`btm`), `jq`, `gh`, `git`, `python`. |
| **Node & Windows Apps** | **Scoop + `fnm`** | `fnm` (Fast Node Manager), `CascadiaCode-NF` (`CaskaydiaCove Nerd Font`), `7zip`. |
| **Standalone Terminal** | **Windows Terminal (`wt.exe`)** | Launches `zsh.exe -i -l` directly with `MSYSTEM=UCRT64` (skipping `cmd.exe` / `msys2_shell.cmd`). |
| **Editor & Tasks** | **VS Code** | Uses `UCRT64 (zsh)` for both `defaultProfile.windows` and `automationProfile.windows`, plus MSYS2 `git.exe`. |
| **AI Coding Agent** | **Google Antigravity** | Global `ucrt64-shell` rule plugin ensures agent terminal commands always execute inside MSYS2 UCRT64 Zsh instead of PowerShell. |

---

## Repository Layout & Target Paths

```text
dotfiles/
├── msys2/
│   ├── .zshenv                         -> C:\msys64\home\<user>\.zshenv
│   ├── .zshrc                          -> C:\msys64\home\<user>\.zshrc
│   ├── .gitconfig                      -> C:\msys64\home\<user>\.gitconfig
│   ├── .ssh/config                     -> C:\msys64\home\<user>\.ssh\config
│   └── packages.txt                    # Explicit MSYS2/UCRT64 package list (`pacman -Qqe`)
├── windows-terminal/
│   └── settings.json                   -> %LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json
├── vscode/
│   ├── settings.json                   -> %APPDATA%\Code\User\settings.json
│   └── extensions.txt                  # Installed VS Code extensions (`code --list-extensions`)
├── antigravity/
│   └── plugins/
│       └── ucrt64-shell/               -> %USERPROFILE%\.gemini\config\plugins\ucrt64-shell\
│           ├── plugin.json
│           └── rules/AGENTS.md
├── scoop/
│   └── scoopfile.json                  # Scoop buckets & apps (`scoop import scoop/scoopfile.json`)
└── legacy/
    └── .bashrc                         # Archived Git Bash / Scoop .bashrc setup
```

---

## Key Shell Performance Optimizations

MSYS2's POSIX `fork()` emulation on Windows makes extra subprocess spawns expensive during shell initialization. This setup keeps startup fast across `wt.exe` and VS Code via:

1. **Direct `zsh.exe` Launch:** Both Windows Terminal and VS Code invoke `C:\msys64\usr\bin\zsh.exe -i -l` directly with `MSYSTEM=UCRT64`, `CHERE_INVOKING=1`, `LANG=en_US.UTF-8`, `TZ=Asia/Bangkok`, and `__MSYS2_WINDOWS_VERSION_WARNING_DONE=true`—bypassing `cmd.exe`, `msys2_shell.cmd`, `locale.exe`, `tzset.exe`, and `uname.exe`.
2. **Direct `fnm` Binary Path:** Places `$WIN_HOME/scoop/apps/fnm/current` ahead of `scoop/shims` on `PATH` so `fnm` runs directly without spawning Scoop's `.exe` shim wrapper on startup or `cd`.
3. **24-Hour Cached `compinit -C` + `.zwc` Bytecode:** Audits completions at most once per 24 hours (`touch ~/.zcompdump` on refresh), compiles `~/.zcompdump.zwc` asynchronously, and includes `/ucrt64/share/zsh/site-functions` (`_eza`, `_bat`, `_fd`, `_rg`, `_gh`).
4. **Zero-Subprocess Git Prompt (`_zsh_git_prompt`):** Reads `.git/HEAD` (including worktrees, submodules, and detached HEADs) in pure Zsh (<1 ms) instead of `vcs_info` (~200–270 ms probing 13 VCS backends).
5. **Cached `LS_COLORS` (`~/.dircolors.zsh`):** Caches `dircolors -b` output automatically and only regenerates if `/etc/DIR_COLORS` changes.
6. **Zero-Fork VS Code Shell Integration Patch:** Sources VS Code's `shellIntegration-rc.zsh` via a pure-Zsh path glob (no `code --locate-shell-integration-path` Electron spawn) and overrides `__vsc_escape_value`, `__vsc_update_cwd`, `__vsc_command_output_start`, and `__vsc_update_prompt` via a one-shot `precmd` hook so MSYS2 doesn't fork a subprocess per character in `$PWD` or commands (~450 ms → <0.3 ms).
7. **Non-Blocking `ssh-add`:** Reuses `~/.ssh/agent.env` when alive and backgrounds `ssh-add` on cold start.

---

## New Device Bootstrap Guide

### 1. Install Scoop, Fonts & `fnm`

1. Install Scoop and import buckets/apps (`7zip`, `CascadiaCode-NF`, `fnm`) in PowerShell:

   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
   irm get.scoop.sh | iex
   scoop install git
   scoop import .\scoop\scoopfile.json
   ```

2. Install and set a default Node.js LTS version:

   ```powershell
   fnm install --lts
   fnm default lts-latest
   ```

### 2. Install MSYS2 & UCRT64 Packages

1. Install [MSYS2](https://www.msys2.org/) to `C:\msys64`.
2. Open **MSYS2 UCRT64** and install all tracked packages:

   ```sh
   pacman -Syu
   pacman -S --needed - < msys2/packages.txt
   ```

3. Clone `zsh-autosuggestions`:

   ```sh
   git clone https://github.com/zsh-users/zsh-autosuggestions ~/.zsh/plugins/zsh-autosuggestions
   ```

### 3. Copy MSYS2 Dotfiles & Configure SSH Commit Signing

1. Copy the shell, Git, and SSH configs inside MSYS2 (`~` = `/home/<user>`):

   ```sh
   cp msys2/.zshenv msys2/.zshrc msys2/.gitconfig ~/
   mkdir -p ~/.ssh/sockets
   cp msys2/.ssh/config ~/.ssh/config
   chmod 700 ~/.ssh ~/.ssh/sockets
   chmod 600 ~/.ssh/config
   ```

2. Set up your `~/.ssh/id_ed25519` key pair (pick one):

   * **Option A — Restore backed-up key from Proton Pass:**
     Save the **Private key** to `~/.ssh/id_ed25519` and **Public key** to `~/.ssh/id_ed25519.pub`, then normalize line endings to Unix `LF` and lock down permissions (OpenSSH rejects CRLF or loose permissions):

     ```sh
     sed -i 's/\r$//' ~/.ssh/id_ed25519 ~/.ssh/id_ed25519.pub
     chmod 600 ~/.ssh/id_ed25519
     chmod 644 ~/.ssh/id_ed25519.pub
     ```

   * **Option B — Generate a new per-device SSH key:**
     Generate a fresh key pair and upload `~/.ssh/id_ed25519.pub` to GitHub as **both** an Authentication Key and a Signing Key:

     ```sh
     ssh-keygen -t ed25519 -C "27491616+wahyusa@users.noreply.github.com" -f ~/.ssh/id_ed25519
     ```

3. Create `~/.ssh/allowed_signers` so Git's SSH commit signing (`gpg.format = ssh` in `msys2/.gitconfig`) can sign and verify commits locally:

   ```sh
   printf "%s %s\n" "$(git config --global user.email)" "$(cat ~/.ssh/id_ed25519.pub)" > ~/.ssh/allowed_signers
   chmod 600 ~/.ssh/allowed_signers
   ```

### 4. Restore Windows Terminal & VS Code Configs

1. **Windows Terminal:** Copy `windows-terminal/settings.json` to:

   ```text
   %LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json
   ```

2. **VS Code Settings:** Copy `vscode/settings.json` to `%APPDATA%\Code\User\settings.json`.
   *(If your Windows username on the new machine is not `ThinkPad`, update `"HOME": "/home/<your-username>"` in `vscode/settings.json`.)*

3. **VS Code Extensions:** Install all tracked extensions from MSYS2:

   ```sh
   xargs -L 1 code --install-extension < vscode/extensions.txt
   ```

### 5. Restore Antigravity Customizations

1. Copy `antigravity/plugins/ucrt64-shell` to:

   ```text
   %USERPROFILE%\.gemini\config\plugins\ucrt64-shell
   ```

   *(If your Windows username is not `ThinkPad`, update the `ThinkPad` path references in `rules/AGENTS.md`.)*

2. Re-install optional Marketplace plugins from Antigravity's **Plugins / Customizations** tab as needed:
   * `cloudflare`
   * `chrome-devtools-plugin`
   * `modern-web-guidance-plugin`

### 6. Recommended Windows Defender Exclusions

To minimize first-launch POSIX `fork()` scanning latency on Windows, add these folder exclusions in **Windows Security → Virus & threat protection → Exclusions**:

* `C:\msys64`
* `%LOCALAPPDATA%\fnm_multishells`
