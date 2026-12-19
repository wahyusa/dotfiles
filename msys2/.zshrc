# Explicitly map the Windows User Profile path (portable across Windows usernames, zero subprocesses)
export WIN_HOME="/c/Users/${USERNAME:-${USER:-${(%):-%n}}}"

# Put fnm directly ahead of Scoop shims to avoid spawning the Scoop .exe shim wrapper,
# and consolidate user PATH entries in one place
export PATH="$HOME/.local/bin:$WIN_HOME/scoop/apps/fnm/current:$WIN_HOME/scoop/shims:$PATH:$WIN_HOME/AppData/Local/Programs/Microsoft VS Code/bin"

# Initialize Zoxide
# eval "$(zoxide init zsh)"

# Initialize FNM (Fast Node Manager) for Zsh
eval "$(fnm env --use-on-cd --shell zsh)"

# Modern CLI tool aliases
alias ls='eza --icons=auto'
alias ll='eza -al --icons=auto'
alias tree='eza --tree --icons=auto'
alias cat='bat'
alias find='fd'
alias grep='rg'

# MSYS2 SSH-Agent Initialization
SSH_ENV="$HOME/.ssh/agent.env"
if [[ -r "$SSH_ENV" ]]; then
    source "$SSH_ENV" > /dev/null
fi
if [[ -z "$SSH_AGENT_PID" ]] || ! kill -0 "$SSH_AGENT_PID" >/dev/null 2>&1; then
    ssh-agent > "$SSH_ENV"
    source "$SSH_ENV" > /dev/null
    (ssh-add ~/.ssh/id_ed25519 >/dev/null 2>&1 &)
fi

# ==========================================
# Zsh Plugins
# ==========================================
# 1. Load Autosuggestions
source ~/.zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh

# 2. Keep Right-Arrow bound to forward-char
# zsh-autosuggestions wraps forward-char by default (accepts at EOL, moves cursor mid-line)
bindkey '^[[C' forward-char
bindkey '^[OC' forward-char

# 3. Load Syntax Highlighting (MUST BE LAST LINE)

# ==========================================
# Pure Zsh Minimal Prompt (Zero-Subprocess Git Info)
# ==========================================
# Fast pure-Zsh Git branch reader (<1 ms vs ~200-270 ms for vcs_info)
_zsh_git_prompt() {
    vcs_info_msg_0_=""
    local dir="$PWD" prev="" head_file="" line="" gitdir=""
    while [[ -n "$dir" && "$dir" != "$prev" ]]; do
        if [[ -d "$dir/.git" ]]; then
            head_file="$dir/.git/HEAD"
            break
        elif [[ -f "$dir/.git" ]]; then
            IFS= read -r line < "$dir/.git" 2>/dev/null
            if [[ "$line" == "gitdir: "* ]]; then
                gitdir="${line#gitdir: }"
                [[ "$gitdir" != /* ]] && gitdir="$dir/$gitdir"
                head_file="$gitdir/HEAD"
            fi
            break
        fi
        prev="$dir"
        dir="${dir:h}"
    done

    [[ -n "$head_file" && -r "$head_file" ]] || return 0
    IFS= read -r line < "$head_file" 2>/dev/null || return 0

    local branch=""
    if [[ "$line" == "ref: refs/heads/"* ]]; then
        branch="${line#ref: refs/heads/}"
    elif [[ "$line" == "ref: "* ]]; then
        branch="${line#ref: }"
    else
        branch="${line[1,7]}"
    fi

    if [[ -n "$branch" ]]; then
        branch="${branch//\%/%%}"
        vcs_info_msg_0_=" %F{242}git:(%f%F{magenta}${branch}%f%F{242})%f"
    fi
}
autoload -Uz add-zsh-hook
add-zsh-hook precmd _zsh_git_prompt

# Enable dynamic variable substitution in the prompt
setopt PROMPT_SUBST

# Define the Left Prompt structure
# Format: username@UCRT64 ~/directory git:(branch) %
PROMPT='%F{green}%n%f@%F{cyan}UCRT64%f %F{blue}%~%f${vcs_info_msg_0_} %# '

# Define the Right Prompt structure (Optional)
# Displays a red 'X' and the error code if the last command failed
RPROMPT='%(?..%F{red}✘ %?%f)'

# ==========================================
# History Substring Search (Native Zsh)
# ==========================================
# Bind Up/Down arrows to search history based on current input
bindkey '^[[A' history-beginning-search-backward
bindkey '^[[B' history-beginning-search-forward

# ==========================================
# Native Zsh Tab Completion Menu (Cached)
# ==========================================
# Include UCRT64/MINGW zsh completions (eza, bat, fd, rg, gh, etc.)
[[ -n "$MINGW_PREFIX" && -d "$MINGW_PREFIX/share/zsh/site-functions" ]] && fpath=("$MINGW_PREFIX/share/zsh/site-functions" $fpath)

# Rebuild completion dump at most once every 24 hours; otherwise load cached dump
autoload -Uz compinit
() {
    setopt localoptions extendedglob
    if [[ ! -f ~/.zcompdump || -n ~/.zcompdump(#qN.mh+24) ]]; then
        compinit
        touch ~/.zcompdump
    else
        compinit -C
    fi
}
if [[ -f ~/.zcompdump && ( ! -f ~/.zcompdump.zwc || ~/.zcompdump -nt ~/.zcompdump.zwc ) ]]; then
    { zcompile ~/.zcompdump } &!
fi

# Enable the interactive, arrow-key navigable menu
zstyle ':completion:*' menu select

# Enable case-insensitive matching (e.g., typing "do" matches "Documents")
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'

# Group completion results by category (e.g., aliases, functions, files)
zstyle ':completion:*' group-name ''

# ==========================================
# LS_COLORS & Completion Menu Color Mapping
# ==========================================
# 1. Cache GNU coreutils/LS_COLORS output instead of spawning dircolors on every launch
if [[ ! -f ~/.dircolors.zsh || /etc/DIR_COLORS -nt ~/.dircolors.zsh ]]; then
    TERM="${TERM:-xterm-256color}" dircolors -b > ~/.dircolors.zsh 2>/dev/null
fi
[[ -r ~/.dircolors.zsh ]] && source ~/.dircolors.zsh

# 2. Force the Zsh completion menu to use the LS_COLORS definitions
# This bridges eza/ls coloring rules directly into the tab menu
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"


# Auto-convert pasted Windows paths (e.g. C:\Users\...) to POSIX paths (/c/Users/...)
winpath-bracketed-paste() {
    local pasted
    zle .bracketed-paste pasted

    # Strip surrounding quotes if copied via Explorer's "Copy as path"
    local clean="$pasted"
    if [[ "$clean" == \"*\" ]]; then
        clean="${clean:1:-1}"
    fi

    # Convert single-line Windows drive paths (e.g. C:\...)
    if [[ "$clean" != *$'\n'* && "$clean" =~ '^[A-Za-z]:\\.*' ]]; then
        local posix_path
        posix_path="$(cygpath -u -- "$clean")"
        pasted="${(q)posix_path}"
    fi

    LBUFFER+="$pasted"
}
zle -N bracketed-paste winpath-bracketed-paste

# ==========================================
# VS Code / Antigravity Terminal Shell Integration
# ==========================================
if [[ "$TERM_PROGRAM" == "vscode" ]]; then
    # If VS Code did not auto-inject via ZDOTDIR, source shellIntegration-rc.zsh directly (<0.5 ms)
    if [[ "$VSCODE_INJECTION" != "1" && -z "$VSCODE_SHELL_INTEGRATION" ]]; then
        for _vsc_si in "$WIN_HOME/AppData/Local/Programs/Microsoft VS Code"/*/resources/app/out/vs/workbench/contrib/terminal/common/scripts/shellIntegration-rc.zsh(N[-1]); do
            source "$_vsc_si"
        done
        unset _vsc_si
    fi

    # Install zero-fork overrides via a one-shot precmd hook so they apply AFTER
    # VSCODE_INJECTION finishes defining __vsc_escape_value (which runs after .zshrc returns)
    _vsc_apply_msys2_fast_hooks() {
        precmd_functions=(${precmd_functions:#_vsc_apply_msys2_fast_hooks})
        unfunction _vsc_apply_msys2_fast_hooks 2>/dev/null
        (( ${+functions[__vsc_escape_value]} )) || return 0

        __vsc_escape_value() {
            builtin emulate -L zsh
            builtin local LC_ALL=C str="$1"
            if [[ "$str" == *[[:cntrl:]]* ]]; then
                builtin local i byte token out="" val
                for (( i = 0; i < ${#str}; ++i )); do
                    byte="${str:$i:1}"
                    val=$(( #byte ))
                    if (( val < 31 )); then
                        builtin printf -v token '\\x%02x' "$val"
                    elif [[ "$byte" == "\\" ]]; then
                        token="\\\\"
                    elif [[ "$byte" == ";" ]]; then
                        token="\\x3b"
                    else
                        token="$byte"
                    fi
                    out+="$token"
                done
                builtin print -r -- "$out"
            else
                str="${str//\\/\\\\}"
                str="${str//;/\\x3b}"
                builtin print -r -- "$str"
            fi
        }
        __vsc_escape_fast() {
            builtin emulate -L zsh
            if [[ "$1" == *[[:cntrl:]]* ]]; then
                REPLY="$(__vsc_escape_value "$1")"
            else
                REPLY="${1//\\/\\\\}"
                REPLY="${REPLY//;/\\x3b}"
            fi
        }
        __vsc_update_cwd() {
            __vsc_escape_fast "$PWD"
            builtin printf '\e]633;P;Cwd=%s;%s\a' "$REPLY" "$__vsc_nonce"
        }
        __vsc_command_output_start() {
            __vsc_escape_fast "$__vsc_current_command"
            builtin printf '\e]633;E;%s;%s\a' "$REPLY" "$__vsc_nonce"
            builtin printf '\e]633;C\a'
        }
        __vsc_update_prompt() {
            __vsc_prior_prompt="$PS1"
            __vsc_prior_prompt2="$PS2"
            __vsc_in_command_execution=""
            PS1="%{"$'\e]633;A\a'"%}${PS1}%{"$'\e]633;B\a'"%}"
            PS2="%{"$'\e]633;F\a'"%}${PS2}%{"$'\e]633;G\a'"%}"
            if [[ -n "$RPROMPT" ]]; then
                __vsc_prior_rprompt="$RPROMPT"
                RPROMPT="%{"$'\e]633;H\a'"%}${RPROMPT}%{"$'\e]633;I\a'"%}"
            fi
        }
    }
    precmd_functions=(_vsc_apply_msys2_fast_hooks ${precmd_functions:#_vsc_apply_msys2_fast_hooks})
fi
