#!/bin/bash
set -euo pipefail
# Environment variables (.env is machine-local, not templated)

setup_env() {
  print_status "Checking environment file..."

  if [[ -f "$DOTFILES_DIR/.env" ]]; then
    print_success ".env already exists (mode $(stat -c '%a' "$DOTFILES_DIR/.env"))"
    return 0
  fi

  print_warning "No .env present — it is gitignored and managed by hand"
  print_warning "Create $DOTFILES_DIR/.env with mode 600 and add the keys you need"
  print_warning "(previously rendered from .env.tmpl via Bitwarden; that template was removed)"
  return 0
}
