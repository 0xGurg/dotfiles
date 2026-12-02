# Arch Machine Status

> Last updated: 2026-12-02
>
> Roles: personal workstation / gaming / media server (Jellyfin) / LAN file
> share (SMB on `/srv/data`)

## Hardware

| Component | Detail |
|---|---|
| CPU | Intel i5-9400 |
| RAM | 32 GiB |
| GPU (iGPU) | Intel UHD Graphics 630 |
| GPU (dGPU) | NVIDIA GTX 1650 Mobile / Max-Q (TU117M) |
| OS disk | `nvme0n1` 476.9G ADATA SX8200PNP |
| Data disk | `sda` 931.5G WD HDD |
| Network | Realtek 1 GbE, IP `10.0.1.122/24` |
| Boot | UEFI, Secure Boot enabled |

---

## OS

- Arch Linux, kernel `7.3.6-arch1-2`
- Bootloader: GRUB
- Filesystem: Btrfs
- ESP at `/efi` (1G FAT32)
- No LUKS, no disk swap
- zram active: 4G zstd at `/dev/zram0`

### Btrfs subvolumes — `nvme0n1p2`

| Subvolume | Mountpoint | Purpose |
|---|---|---|
| `@` | `/` | Root |
| `@home` | `/home` | User data, dotfiles, configs |
| `@log` | `/var/log` | System logs |
| `@pkg` | `/var/cache/pacman/pkg` | Package cache |
| `@fast_games` | `/fast_games` | Steam, Lutris game libraries |

All with `compress=zstd:3`, `ssd`, `discard=async`, `space_cache=v2`.

### Filesystems — `sda1`

| Subvolume | Mountpoint | Purpose |
|---|---|---|
| top-level | `/srv/data` | Backups + general bulk storage (no share) |

Btrfs with `compress=zstd:3`, `discard=async`.

---

## Security

- **Secure Boot**: enabled, custom keys via `sbctl` — all EFI binaries signed
- **Firewall**: UFW active, default deny incoming / allow outgoing

---

## Desktop

- **Compositor**: Hyprland (Wayland)
- **Terminal**: Ghostty
- **NVIDIA driver**: `nvidia-open` 620.73.04, `nvidia-utils` + `lib32-nvidia-utils`
- **Mesa**: 26.3.1 (Intel iGPU)
- **Audio**: PipeWire + WirePlumber
- **Screen sharing**: Discord → `xdg-desktop-portal-hyprland`; the picker is
  `hyprland-share-picker`, linked against `libhyprtoolkit.so.7`

### Known pitfalls

- **AUR `-git` hypr libraries break repo binaries.** `hyprtoolkit-git` (pulled
  in as a dependency of `hyprlauncher-git`) made `hyprland-share-picker`
  segfault at startup (`Hyprtoolkit::IElement::setRepositioned`, SIGSEGV), so
  screen sharing silently did nothing — no picker, no portal error. Fixed
  2026-12-02 by removing `hyprlauncher-git` and restoring `hyprtoolkit` from
  `extra`. `hyprutils-git` and `hyprwire-git` are still installed and
  soname-compatible; do not let a `-git` rebuild of `hyprtoolkit` back in.

---

## Services

| Service | State | Notes |
|---|---|---|
| `ufw` | enabled, active | See firewall section above |
| `snapper-timeline.timer` | enabled, active | Hourly root snapshots |
| `snapper-cleanup.timer` | enabled, active | Prunes old root snapshots |
| `snapper-rsync-backup.timer` | enabled, active | Daily 03:30 rsync to HDD |
| `pipewire` + `wireplumber` | — (user) | Audio routing |

---

## Package Management

Declarative via **bigkis** at `~/.config/bigkis/system.toml`.

Backends: pacman, AUR (`yay`), Flatpak, pnpm.

Apply with: `bigkis apply`

Imperative exceptions (not declarative, must be reinstalled manually):

- `rtk` — installed to `~/.local/bin` via its own script
  (`curl -fsSL https://raw.githubusercontent.com/rtk-ai/rtk/master/install.sh | sh`)

---

## Snapshots and Backup

### Snapper — NVMe

Both `root` and `home` Snapper configs exist.

| Config | Subvolume | Snapshot path |
|---|---|---|
| `root` | `/` | `/.snapshots/N/snapshot` |
| `home` | `/home` | `/home/.snapshots/N/snapshot` |

Snapshot retention on NVMe:

| Type | Limit |
|---|---|
| Hourly | 8 |
| Daily | 7 |
| Weekly | 0 |
| Monthly | 3 |
| Yearly | 0 |

### Rsync backup — HDD

Script: `scripts/snapper-rsync-backup.sh`
Installed as: `/usr/local/libexec/snapper-rsync-backup.sh` (root-owned) plus
`/usr/local/libexec/lib/ui.sh` — the unit never executes the dotfiles clone,
which the user can write to
Schedule: daily at 03:30 via systemd timer
Method: `rsync -aHAXS --delete --link-dest=<previous>` per Snapper config
Retention: 10 backups per config
Hardening: `ProtectSystem=strict`, `ProtectHome=read-only`,
`ReadWritePaths=/srv/data`, `NoNewPrivileges=yes`
Excluded: `/var/lib/flatpak` — regenerable with `flatpak install`, and its
OSTree objects (mtime 0, same-size rewrites) defeat rsync's size+mtime check

### Restore verification

Run 2026-12-02: latest root backup checksum-compared against its source snapshot
(`rsync -aHAXcn --delete /.snapshots/<n>/snapshot/ /srv/data/snapper-backup/<ts>/`):

- 242,765 files, **0 missing, 0 extra**
- the only differing files (41) are `/var/lib/flatpak/repo/objects/*` — OSTree
  objects stored with `mtime 0` whose content changed at the same size, so
  rsync's size+mtime heuristic skipped them and kept the older copy
- no user or system configuration files differed

```
/srv/data/snapper-backup/           ← root snapshots
/srv/data/home-snapper-backup/      ← home snapshots
```

### What is protected

- ✅ Root subvolume (system configs, packages, etc.)
- ✅ `/home`

### What is NOT protected

- ❌ Installed packages — reinstall via `bigkis apply`
- ❌ Bootloader/EFI state — reinstall via `grub-install`
- ❌ `/srv/data` (HDD share/media) and `/fast_games` (games, re-downloadable)

### Bare-metal recovery

1. Install new NVMe
2. Reinstall Arch with same layout (btrfs, grub, subvolumes)
3. Restore root: `rsync -aHAXS --delete /srv/data/snapper-backup/<latest>/ /mnt/`
4. Restore home: `rsync -aHAXS --delete /srv/data/home-snapper-backup/<latest>/ /mnt/home/`
5. `grub-install` + `grub-mkconfig` from chroot
6. Reboot, then `bigkis apply`

---

## Media server (Jellyfin)

- Plex is still installed, enabled, and active — removal is pending, not done.
  It runs with no libraries configured and the media dirs under `/srv/data`
  are empty. Jellyfin replaces it.
- Packages: `jellyfin-server`, `jellyfin-web` (both in `extra`) — declared in
  bigkis, installed on the next `bigkis apply`.
- Planned service: `sudo systemctl enable --now jellyfin`.
- LAN access: UFW defaults to deny incoming, so allow TCP 8096 from
  `10.0.1.0/24` or keep it localhost/reverse-proxy only.
- Media location: TBD. `/srv/data` works and is ordinary storage, but it shares
  the HDD with snapper backups — no quota separates the two.

---

## LAN file sharing (SMB)

Kept on purpose: the machine is no longer a NAS, but `/srv/data` stays available
to the LAN.

- Services: `smb` + `nmb`, both enabled and active
- Packages: `samba` + `avahi` declared in bigkis — **do not remove them**, or
  `bigkis apply` will uninstall the share
- Share: `[data]` → `/srv/data`, `valid users = gurg`, read/write
- Config: `/etc/samba/smb.conf` (not package-owned); Avahi advertises the share
  via `/etc/avahi/services/smb.service` so it shows up as `prometheus.local`
- SMB account: `gurg` — set or reset with `sudo smbpasswd -a gurg`
- Firewall: UFW already allows TCP 445 from `10.0.1.0/24`. mDNS (UDP 5353) is
  not allowed yet, so name discovery needs that rule too
- Caution: the share exposes the whole HDD, including `snapper-backup/` and
  `home-snapper-backup/`. Anyone with the SMB credentials can delete backups.

---

## Pending Setup

### High priority

- [ ] Re-install updated systemd units for backup timer (`systemctl daemon-reload`)
- [x] Reboot into kernel 7.3.6 (done — nvidia 620.73.04 matches the loaded module)

### Decommission (Plex → Jellyfin)

- [ ] `systemctl disable --now plexmediaserver`
- [ ] `sudo bigkis apply` — removes plex; **samba and avahi stay** (LAN share)
- [ ] Allow mDNS so the share is discoverable by name:
      `sudo ufw allow from 10.0.1.0/24 to any port 5353 proto udp`
- [ ] Add Jellyfin to the LAN if wanted:
      `sudo ufw allow from 10.0.1.0/24 to any port 8096 proto tcp`

### Gaming

- [ ] Configure Lutris library at `/fast_games/lutris` (Steam already uses
      `/fast_games/SteamLibrary`)

### Jellyfin

- [ ] `sudo systemctl enable --now jellyfin`
- [ ] Decide media location (`/srv/data` vs NVMe) and point libraries at it

---

## Explicitly out of scope

This machine is no longer a NAS. There is no drive pool, no network share, and
no mDNS discovery. The HDD (`sda`) stays a single bulk disk: snapper backups
plus general storage.
