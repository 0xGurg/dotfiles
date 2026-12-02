#!/bin/bash
set -euo pipefail
# Post-install — enable services and print next steps

post_install() {
  if [[ "$OS" == "arch" ]]; then
    print_status "Enabling services..."

    if command -v ufw &> /dev/null; then
      sudo systemctl enable --now ufw 2>/dev/null && print_success "UFW enabled" || true
    fi

    if [[ -f "$DOTFILES_DIR/scripts/snapper-rsync-backup.timer" ]]; then
      # The unit hardens the job and runs a root-owned copy: never execute the
      # script straight out of the user-writable dotfiles clone.
      sudo install -Dm755 "$DOTFILES_DIR/scripts/snapper-rsync-backup.sh" \
        /usr/local/libexec/snapper-rsync-backup.sh
      sudo install -Dm755 "$DOTFILES_DIR/scripts/lib/ui.sh" \
        /usr/local/libexec/lib/ui.sh
      sudo install -Dm644 "$DOTFILES_DIR/scripts/snapper-rsync-backup.service" \
        /etc/systemd/system/snapper-rsync-backup.service
      sudo install -Dm644 "$DOTFILES_DIR/scripts/snapper-rsync-backup.timer" \
        /etc/systemd/system/snapper-rsync-backup.timer
      sudo systemctl daemon-reload
      sudo systemctl enable --now snapper-rsync-backup.timer
      print_success "snapper-rsync-backup.timer enabled (script in /usr/local/libexec)"
    fi

    echo ""
    print_status "Secure Boot setup (run manually after setup completes):"
    echo "  Step 1 — Generate keys : scripts/sbctl-setup.sh"
    echo "  Step 2 — Reboot into BIOS, delete existing Secure Boot keys (enter Setup Mode)"
    echo "  Step 3 — Enroll & sign  : scripts/sbctl-sign.sh"
  fi
}
