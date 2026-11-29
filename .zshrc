# ============================================================================
# OS DETECTION
# ============================================================================
case "$(uname -s)" in
  Darwin*) OS="macos" ;;
  Linux*)  OS="linux"  ;;
esac

# ============================================================================
# SHELL OPTIONS
# ============================================================================
setopt AUTO_CD
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt SHARE_HISTORY
HISTSIZE=10000
SAVEHIST=10000

# ============================================================================
# ENVIRONMENT VARIABLES
# ============================================================================
[[ "$OS" == "macos" ]] && export TMPDIR="$(getconf DARWIN_USER_TEMP_DIR)"
export PATH="$HOME/go/bin:$HOME/.local/bin:$PATH"
export STARSHIP_CONFIG="$HOME/.config/starship/starship.toml"
export EDITOR=nvim

# Load secrets from .env (gitignored)
if [[ -f "$HOME/dotfiles/.env" ]]; then
	if [[ -o allexport ]]; then
		source "$HOME/dotfiles/.env"
	else
		set -a
		source "$HOME/dotfiles/.env"
		set +a
	fi
fi

# ============================================================================
# ALIASES
# ============================================================================

# System
alias cl="clear"
alias ff="fastfetch"
alias q="exit"
alias setup="$HOME/dotfiles/scripts/setup.sh"
alias sz="source ~/.zshrc"

# Directory Navigation (zoxide: use `z` for smart cd, `zi` for interactive)
alias ..="z .."
alias ...="z ../.."
alias ....="z ../../.."
alias -- -="z -"

# Editor
alias nv="nvim"
alias nvh="nvim ."
[[ "$OS" == "macos" ]] && alias nvhc="$HOME/dotfiles/scripts/nvhc.sh"

# OpenCode — oc/occ = personal, ocw/ocwc = work (IOBonzai only)
# Work needs --standalone: the shared background service ignores per-invocation env.
alias oc="opencode"
alias occ="opencode -c"
alias ocw="OH_MY_OPENCODE_SLIM_PRESET=work OC_COUNCIL_SUFFIX=-work OPENCODE_CONFIG=$HOME/.config/opencode/profiles/work/opencode.json opencode --standalone"
alias ocwc="ocw -c"
alias occheck="$HOME/dotfiles/scripts/opencode-models-check.sh"

# Secrets
alias ssh-sync="python3 $HOME/dotfiles/scripts/inject-secrets.py"

# Git
alias gpo="git pull origin --no-rebase"
alias glog="git log --graph --topo-order --pretty='%w(100,0,6)%C(yellow)%h%C(bold)%C(black)%d %C(cyan)%ar %C(green)%an%n%C(bold)%C(white)%s %N' --abbrev-commit"
alias lg="lazygit"

# Wireguard
alias wg="sudo wg"
alias wgu="wg-quick up"
alias wgd="wg-quick down"

# ============================================================================
# PKGUP - Declarative Package Manager (macOS: Homebrew, Arch: bigkis)
# ============================================================================
pkgup() {
  if [[ "$OS" == "macos" ]]; then
    local cleanup_list
    cleanup_list=$(brew bundle cleanup --file="$HOME/dotfiles/Brewfile" 2>/dev/null | grep -Ev '^(Would remove|Would `brew cleanup`|Run `brew bundle cleanup)')
    if [[ -n "$cleanup_list" ]]; then
      echo "The following packages are not in Brewfile and would be removed:"
      echo "$cleanup_list"
      if read -q "REPLY?Proceed with cleanup? (y/N) "; then
        echo ""
        brew update && brew bundle install --verbose --file="$HOME/dotfiles/Brewfile" \
          && brew bundle cleanup --force --file="$HOME/dotfiles/Brewfile" && brew upgrade
      else
        echo ""
        brew update && brew bundle install --verbose --file="$HOME/dotfiles/Brewfile" && brew upgrade
      fi
    else
      brew update && brew bundle install --verbose --file="$HOME/dotfiles/Brewfile" && brew upgrade
    fi
  elif [[ "$OS" == "linux" ]]; then
    sudo env "PATH=$PATH" bigkis --config "$HOME/.config/bigkis/system.toml" apply || return 1
  fi
}

# ============================================================================
# BAT (Modern cat replacement)
# ============================================================================
if command -v bat &> /dev/null; then
  alias cat="bat"
  alias rcat="/bin/cat"
  export MANPAGER="sh -c 'col -bx | bat -l man -p'"
fi

# ============================================================================
# KEY BINDINGS
# ============================================================================
bindkey jj vi-cmd-mode

# ============================================================================
# FUNCTIONS
# ============================================================================

# Kill process on specific port
killport() {
  if [[ "$OS" == "macos" ]]; then
    lsof -ti:"$1" | xargs kill -9
  else
    fuser -k "$1"/tcp 2>/dev/null
  fi
}

# Safe recursive delete with confirmation
unalias rmd 2>/dev/null
rmd() {
  if [[ $# -eq 0 ]]; then
    echo "Usage: rmd <path> [path...]"
    return 1
  fi
  echo "Will permanently delete:"
  printf '  %s\n' "$@"
  if read -q "REPLY?Are you sure? (y/N) "; then
    echo ""
    rm -rf "$@"
  else
    echo -e "\nAborted."
  fi
}

# wg-quick requires bash 4+, but macOS ships with bash 3.2.
# This wrapper forces it to run under Homebrew bash.
if [[ "$OS" == "macos" ]]; then
  function wg-quick() {
    sudo /opt/homebrew/bin/bash /opt/homebrew/bin/wg-quick "$@"
  }
fi

# ============================================================================
# COMPLETIONS & PLUGINS
# ============================================================================

# Initialize zsh completion system (required for kubectl, etc.)
autoload -Uz compinit
if [[ -n ${ZDOTDIR:-$HOME}/.zcompdump(#qN.mh+24) ]]; then
  compinit
else
  compinit -C
fi

# zsh-autosuggestions
if [[ "$OS" == "macos" ]]; then
  ZSH_AUTOSUGGEST_PATH="/opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
else
  ZSH_AUTOSUGGEST_PATH="/usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
fi
[[ -f "$ZSH_AUTOSUGGEST_PATH" ]] && source "$ZSH_AUTOSUGGEST_PATH"

# zsh-syntax-highlighting (must be last)
if [[ "$OS" == "macos" ]]; then
  ZSH_SYNTAX_HIGHLIGHTING_PATH="/opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
else
  ZSH_SYNTAX_HIGHLIGHTING_PATH="/usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
fi
[[ -f "$ZSH_SYNTAX_HIGHLIGHTING_PATH" ]] && source "$ZSH_SYNTAX_HIGHLIGHTING_PATH"

# Kubernetes completion (cached for speed)
if command -v kubectl &> /dev/null; then
  KUBECTL_COMPLETION_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/kubectl-completion.zsh"
  if [[ ! -f "$KUBECTL_COMPLETION_CACHE" || $(command -v kubectl) -nt "$KUBECTL_COMPLETION_CACHE" ]]; then
    mkdir -p "$(dirname "$KUBECTL_COMPLETION_CACHE")"
    kubectl completion zsh > "$KUBECTL_COMPLETION_CACHE" 2>/dev/null
  fi
  [[ -f "$KUBECTL_COMPLETION_CACHE" ]] && source "$KUBECTL_COMPLETION_CACHE"
fi

# ============================================================================
# FNM (Fast Node Manager)
# ============================================================================
if command -v fnm &> /dev/null; then
  eval "$(fnm env --use-on-cd --shell zsh)"
fi

# ============================================================================
# ATUIN (Shell History Database)
# ============================================================================
if command -v atuin &> /dev/null; then
  eval "$(atuin init zsh --disable-up-arrow)"
fi

# ============================================================================
# STARSHIP PROMPT
# ============================================================================
if command -v starship &> /dev/null; then
	eval "$(starship init zsh)"
fi

# ============================================================================
# ZOXIDE
# ============================================================================
if command -v zoxide &> /dev/null; then
	eval "$(zoxide init zsh)"
fi

# ============================================================================
# STARTUP
# ============================================================================
# fastfetch runs in .zprofile (login shells only) to avoid slowing down subshells

# ============================================================================
# PNPM (Linux only — macOS uses Homebrew for global node tools)
# ============================================================================
if [[ "$OS" == "linux" ]]; then
  export PNPM_HOME="$HOME/.local/share/pnpm"
  case ":$PATH:" in
    *":$PNPM_HOME:"*) ;;
    *) export PATH="$PNPM_HOME:$PATH" ;;
  esac
fi

# Added by Antigravity
[[ -d "$HOME/.antigravity/antigravity/bin" ]] && export PATH="$HOME/.antigravity/antigravity/bin:$PATH"

# >>> oh-my-opencode-slim background subagents >>>
export OPENCODE_EXPERIMENTAL_BACKGROUND_SUBAGENTS=true
# <<< oh-my-opencode-slim background subagents <<<

# ============================================================================
# MLX LOCAL MODEL SERVER (Apple Silicon, mlx-lm via uv tool)
# ============================================================================
# mlx up | down | status | logs | model
# Bound to 0.0.0.0 so other devices on the home LAN can reach the
# OpenAI-compatible endpoint. No auth: LAN only, never port-forward it.
export MLX_MODEL="${MLX_MODEL:-mlx-community/Qwen3-Coder-30B-A3B-Instruct-4bit}"
export MLX_PORT="${MLX_PORT:-8080}"
export MLX_HOST="${MLX_HOST:-0.0.0.0}"

mlx() {
  local pidfile="$HOME/.cache/mlx-server.pid"
  local logfile="$HOME/.cache/mlx-server.log"
  local ip
  ip="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo localhost)"

  case "${1:-status}" in
    up)
      if [[ -f "$pidfile" ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
        echo "mlx already up (pid $(cat "$pidfile"))"
        return 0
      fi
      mkdir -p "$HOME/.cache"
      nohup mlx_lm.server \
        --model "$MLX_MODEL" \
        --host "$MLX_HOST" \
        --port "$MLX_PORT" \
        >"$logfile" 2>&1 &
      echo $! >"$pidfile"
      sleep 1
      echo "mlx up   pid $(cat "$pidfile")"
      echo "  model  $MLX_MODEL"
      echo "  LAN    http://$ip:$MLX_PORT/v1"
      echo "  local  http://127.0.0.1:$MLX_PORT/v1"
      echo "  log    $logfile"
      ;;
    down)
      if [[ -f "$pidfile" ]]; then
        kill "$(cat "$pidfile")" 2>/dev/null
        rm -f "$pidfile"
        echo "mlx down"
      elif pkill -f mlx_lm.server 2>/dev/null; then
        echo "mlx down"
      else
        echo "mlx not running"
      fi
      ;;
    status)
      if [[ -f "$pidfile" ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
        echo "mlx running (pid $(cat "$pidfile")) -> http://$ip:$MLX_PORT/v1"
        curl -s -m 2 "http://127.0.0.1:$MLX_PORT/v1/models" | head -c 400
        echo
      else
        echo "mlx not running"
      fi
      ;;
    logs)
      tail -f "$logfile"
      ;;
    model)
      echo "$MLX_MODEL"
      ;;
    *)
      echo "usage: mlx {up|down|status|logs|model}"
      echo "  override model: MLX_MODEL=mlx-community/<repo> mlx up"
      ;;
  esac
}

# agent-browser: auto-shutdown the daemon when a session goes idle,
# otherwise headless Chromes accumulate across agent runs.
export AGENT_BROWSER_IDLE_TIMEOUT_MS="${AGENT_BROWSER_IDLE_TIMEOUT_MS:-1800000}"
