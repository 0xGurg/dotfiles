# Dotfiles

Personal configuration files for macOS and Arch Linux, managed with GNU Stow.

## 📁 Structure

```
~/dotfiles/
├── .zshrc              # Zsh shell config (stowed to ~/.zshrc)
├── .zprofile           # Login shell startup (fastfetch runs here)
├── Brewfile            # Homebrew packages (macOS)
├── .config/            # XDG config directory (stowed to ~/.config/)
│   ├── bigkis/         # Arch Linux package declarations (pacman/AUR/flatpak/node)
│   │   └── system.toml
│   ├── starship/       # Starship prompt
│   │   └── starship.toml
│   ├── git/            # Git configuration
│   │   └── config
│   ├── hypr/           # Hyprland window manager (Arch)
│   ├── aerospace/      # Window manager (macOS)
│   ├── atuin/          # Shell history database
│   ├── btop/           # System monitor
│   ├── fastfetch/      # System info
│   ├── ghostty/        # Terminal emulator + themes
│   ├── nvim/           # Neovim editor (see .config/nvim/README.md)
│   ├── opencode/       # OpenCode config
│   ├── raycast/        # Raycast launcher (macOS)
│   └── sketchybar/     # macOS status bar
└── scripts/            # Setup and utility scripts
    ├── setup.sh        # Bootstrap script (macOS + Arch)
    ├── sbctl-setup.sh  # Secure Boot — Part 1: generate keys (Arch)
    ├── sbctl-sign.sh   # Secure Boot — Part 2: enroll + sign (Arch)
    ├── nvhc.sh         # Cursor + Neovim split workflow (macOS)
    └── enable-touchid-sudo.sh
```

## 🚀 Quick Start

### 1. Clone Repository
```bash
git clone <repository-url> ~/dotfiles
cd ~/dotfiles
```

### 2. Run Setup Script
```bash
chmod +x scripts/setup.sh
./scripts/setup.sh
```

The script auto-detects your OS and handles everything:

| Step | macOS | Arch Linux |
|------|-------|------------|
| Package manager | Homebrew | bigkis (pacman + AUR + flatpak + node) |
| Symlinks | `stow .` | `stow .` (macOS-only configs ignored) |
| Default shell | — (zsh is default) | `chsh` to zsh |
| NVIDIA Early KMS | — | `mkinitcpio.conf` + systemd-boot param |
| Auth | Touch ID for sudo | Howdy (facial recognition) |

### 3. Restart Terminal
```bash
source ~/.zshrc
# or just open a new terminal
```

---

## 🔒 Arch Linux — Secure Boot Setup

Secure Boot requires a manual BIOS step so it is handled by two separate scripts, run **after** `setup.sh` completes.

### Part 1 — Generate keys (before BIOS)
```bash
./scripts/sbctl-setup.sh
```
This runs `sbctl status`, creates your signing keys, then prompts you to reboot.

### BIOS step (manual)
1. Enter your BIOS/UEFI firmware (Del, F2, or F12 on boot)
2. Navigate to **Secure Boot** settings
3. **Delete / clear all existing Secure Boot keys** — this puts the firmware into *Setup Mode*
4. Save and boot back into Arch Linux

### Part 2 — Enroll keys & sign EFI binaries (after BIOS)
```bash
./scripts/sbctl-sign.sh
```
This enrolls your keys (including Microsoft keys with `-m` for hardware compatibility), discovers all unsigned EFI binaries via `sbctl verify`, signs each one with `sbctl sign -s` (the `-s` flag saves paths for automatic re-signing on kernel updates), and reboots to activate Secure Boot.

## 🔧 Tools

| Tool | Purpose | Platform |
|------|---------|----------|
| **Neovim** | Code editor (TypeScript/JS focus) | Both |
| **Zsh** | Shell with autosuggestions & syntax highlighting | Both |
| **Starship** | Fast, customizable prompt | Both |
| **Ghostty** | GPU-accelerated terminal emulator | Both |
| **Lazygit** | Terminal UI for git | Both |
| **Zoxide** | Smart directory jumper (`z`, `zi`) | Both |
| **Atuin** | Shell history database with sync | Both |
| **Ollama** | Local LLM runner | Both |
| **OpenCode** | AI coding assistant (OpenAI + Zen free for personal, IOBonzai for work) | Both |
| **AeroSpace** | Window tiling manager | macOS |
| **SketchyBar** | Custom macOS status bar | macOS |
| **Hyprland** | Wayland compositor / tiling WM | Arch |
| **bigkis** | Declarative package manager (pacman/AUR/flatpak/node) | Arch |
| **UFW** | Firewall | Arch |
| **sbctl** | Secure Boot key management | Arch |

## 🔗 Symlink Management with Stow

### Create Symlinks
```bash
cd ~/dotfiles
stow .
```

### Remove Symlinks
```bash
cd ~/dotfiles
stow -D .
```

### Restow (useful after adding new files)
```bash
cd ~/dotfiles
stow -R .
```

## 📦 Package Management

### Update Everything
```bash
pkgup
```

On macOS this runs `brew update && brew bundle install && brew upgrade`.
On Arch it runs `bigkis apply` (pacman + AUR + flatpak + node).

### macOS — Add New Package
Edit `Brewfile` and run `pkgup`.

### Arch — Add New Package
Edit `bigkis/system.toml` and run `pkgup`.

### Arch — Migrating an Existing Box Into bigkis
On a **fresh Arch install**, just run `setup.sh` — it applies `system.toml` as-is.

On a **long-lived Arch box** that already has packages installed outside bigkis,
seed a starter config from the current system once before adopting bigkis:

```bash
bigkis import > ~/.config/bigkis/system.toml
# Review/prune the generated file, then commit it to dotfiles.
```

After that, the normal `pkgup` flow takes over. `bigkis import` is **not** part of
the fresh-install bootstrap — it's a one-time seed for migration.

To detect packages installed ad-hoc later (drift), use `bigkis status` (which
`setup.sh` already runs as a post-flight check).

## 🎨 Customization

### Shell Configuration
Edit `.zshrc` for:
- Aliases
- Functions  
- Environment variables
- Key bindings

Then reload:
```bash
sz  # alias for: source ~/.zshrc
```

### Starship Prompt
Edit `.config/starship/starship.toml` to customize the prompt theme.

### Git Configuration
Edit `.config/git/config` for user settings.

## ⌨️ Key Aliases

| Alias | Command |
|-------|---------|
| `pkgup` | Update all packages (brew on macOS, bigkis on Arch) |
| `sz` | Reload shell config |
| `nv` | Open neovim |
| `nvh` | Open neovim in current dir |
| `nvhc` | Cursor + Neovim split layout |
| `lg` | Open lazygit |
| `ff` | Show system info (fastfetch) |
| `z <dir>` | Smart cd (zoxide) |
| `zi` | Interactive directory picker |

## 🔄 Maintenance

### Reload Configs
```bash
# Shell
sz

# SketchyBar
sketchybar --reload

# AeroSpace
aerospace reload-config

# Neovim
# Restart or :Lazy sync
```

## 🔐 Touch ID for sudo (macOS)

Enable fingerprint authentication instead of password prompts in terminals:

```bash
./scripts/enable-touchid-sudo.sh
```

Or run during initial setup (prompted automatically).

## 🔑 Secrets & Environment Variables

Secrets are stored in `.env` (gitignored). Copy the template on first setup:

```bash
cp .env.tmpl .env
$EDITOR .env
```

Or fill them automatically from Bitwarden:

```bash
python3 scripts/inject-secrets.py
```

| Variable | Purpose |
|----------|---------|
| `IOBONZAI_API_KEY` | IOBonzai LiteLLM gateway key (OpenCode `work` preset) |
| `SANITY_AUTH_TOKEN` | Sanity CMS authentication |

## 🤖 OpenCode Setup

This repo includes a shared [OpenCode](https://opencode.ai) configuration with the
[oh-my-opencode-slim](https://github.com/oh-my-opencode/oh-my-opencode-slim) agent
orchestration plugin.

### Presets

Two profiles, picked by shell alias:

| Alias | Preset | Providers |
|-------|--------|-----------|
| `oc` / `occ` | `personal` (default) | Fallback chains: OpenAI (ChatGPT Go) → OpenCode Go → free Zen (`opencode/*-free`) |
| `ocw` / `ocwc` | `work` | IOBonzai only, enforced by `profiles/work/opencode.json` (`enabled_providers`) |

- Personal chains live in `oh-my-opencode-slim.json`. OpenAI is first so the
  ChatGPT quota is drained before Go usage; explorer falls back to the
  highest-limit Go models (DeepSeek V4.1 Flash, MiMo V2.6 Flash).
- `ocw` runs `opencode --standalone` because the shared background service does not
  see per-invocation env vars (`OPENCODE_CONFIG`, `OH_MY_OPENCODE_SLIM_PRESET`,
  `OC_COUNCIL_SUFFIX`).
- The council pool is `pool` for personal and `pool-work` for work.

### Providers

- **openai** — logs in via ChatGPT account (`/connect` in the TUI).
- **opencode-go** — [OpenCode Go](https://opencode.ai/go) subscription (5h + monthly limits).
- **opencode** (Zen) — free-tier models end in `-free`; paid models bill against the
  Zen credit balance, so personal chains only use `-free` Zen models.
- **iobonzai** — OpenAI-compatible gateway; needs `IOBONZAI_API_KEY` from `.env`.

## 📝 Notes

- **Tested on**: Apple Silicon Macs (M1/M2/M4) and Arch Linux (Intel + NVIDIA)
- **XDG Base Directory**: Follows `~/.config` standard
- **Stow-based**: Uses GNU Stow for symlink management
- **Git-tracked**: All configs versioned for easy restoration
- **Cross-OS configs** are harmless since applications only read their own configuration files

## 📖 Detailed Documentation

- **[Neovim](.config/nvim/README.md)** - Complete LSP setup, keymaps, plugins

---

**For tool-specific documentation, see the README in each folder (e.g., `nvim/README.md`)**
