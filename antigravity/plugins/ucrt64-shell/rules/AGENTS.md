# Default Shell: MSYS2 UCRT64 Zsh

On this Windows machine, the user works exclusively in **MSYS2 UCRT64 Zsh** (`C:/msys64/usr/bin/zsh.exe` with home directory `C:\msys64\home\ThinkPad` / `/home/ThinkPad`).

## Rules for `run_command`

1. **Do NOT run PowerShell cmdlets or expressions** (such as `Get-ChildItem`, `Where-Object`, `Select-Object`, `Invoke-RestMethod`, etc.) unless the user explicitly asks for PowerShell or `cmd.exe`.
2. **Always invoke MSYS2 UCRT64 Zsh** from `run_command` by piping a single-line command string to `zsh.exe -l -s` with `env.exe -u HOME`:
   ```powershell
   'your_zsh_commands_here; #' | C:/msys64/usr/bin/env.exe -u HOME MSYSTEM=UCRT64 CHERE_INVOKING=1 C:/msys64/usr/bin/zsh.exe -l -s
   ```
3. **Key environment details:**
   - **Always pass `-u HOME` to `env.exe`:** The outer host process sets `HOME=C:\Users\ThinkPad`, whereas the user's actual MSYS2 `$HOME` (with `.zshenv`, `.zshrc`, `.ssh`, etc.) is `/home/ThinkPad` (`C:\msys64\home\ThinkPad`). Unsetting `HOME` lets MSYS2 resolve `/home/ThinkPad` properly.
   - **Pipe via stdin (`-s`) and end with `; #`:** Windows PowerShell 5.1 strips inner double quotes from `-c` arguments to native executables and appends `\r\n` when piping strings; piping a single-line command ending in `; #` avoids all Win32 quote mangling and absorbs the trailing `\r`.
   - **Node.js (`fnm`) & interactive tools:** Standard UCRT64 binaries (`eza`, `bat`, `fd`, `rg`, `git`, `jq`, `curl`, compilers) are in `/ucrt64/bin` and available in `-l -s`. When Node/`npm`/`pnpm` (managed via `fnm` in `~/.zshrc`) is needed, add `-i` (`zsh.exe -i -l -s`) or put `/c/Users/ThinkPad/scoop/apps/fnm/current` on `PATH` and run `eval "$(fnm env --shell zsh)"`.
