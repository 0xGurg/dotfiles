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
| Network | WiFi `wlan0`, DHCP `10.0.1.180/24`; Realtek GbE `enp3s0f1` present but down |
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
| top-level | `/srv/data` | Snapper backups + bulk storage, shared read/write over SMB |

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
  2026-12-02: `hyprlauncher-git` removed and `hyprtoolkit`, `hyprutils` and
  `hyprwire` all come from `extra` again. Keep the whole hypr stack on repo
  packages; a `-git` rebuild changes ABI under binaries built against them.

---

## Services

| Service | State | Notes |
|---|---|---|
| `ufw` | enabled, active | See firewall section above |
| `snapper-timeline.timer` | enabled, active | Hourly root + home snapshots |
| `snapper-cleanup.timer` | enabled, active | Prunes old snapshots |
| `snapper-rsync-backup.timer` | enabled, active | Daily 03:30 rsync to HDD |
| `smb` + `nmb` | enabled, active | LAN file share (`[data]` → `/srv/data`) |
| `avahi-daemon` | enabled, active | mDNS, publishes `prometheus.local` |
| `jellyfin` | enabled, active | Media server, `0.0.0.0:8096` |
| `pipewire` + `wireplumber` | socket-activated (user) | Audio routing |
| `xdg-desktop-portal-hyprland` | active (user) | Screen sharing, Discord capture |

---

## Package Management

Declarative via **bigkis** at `~/.config/bigkis/system.toml`.

Backends: pacman, AUR (`yay`), Flatpak, pnpm. bigkis also ships `cargo`,
`pipx` and `goinstall` plugins that are not enabled here — add them to
`[settings].enabled` if a tool needs one of those ecosystems.

Apply with: `bigkis apply`

`bigkis status` currently reports `system matches declaration`. Keep the pacman
list aligned with `Brewfile`: anything available on both platforms is declared
in both.

There are no imperative installs left. `rtk` used to be a `curl | sh` install
into `~/.local/bin`; it is now declared as AUR `rtk-bin` (the AUR also carries a
source-build `rtk`). Note that non-interactive AUR applies cannot answer yay's
sudo prompt — pre-authorize with `sudo -v` or install the built package with
`pacman -U`.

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

- ✅ Root subvolume (`/etc`, `/var`, system configuration)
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

- `jellyfin-server` + `jellyfin-web` installed; `jellyfin` enabled and active,
  listening on `0.0.0.0:8096`.
- LAN: UFW allows TCP 8096 from `10.0.1.0/24`, so it answers on
  `http://prometheus.local:8096` and `http://10.0.1.180:8096`.
- Media: `/srv/data/Videos` (755, currently empty). Jellyfin runs as uid 959 and
  reads world-readable files there without extra permissions.
- Remaining: finish the web wizard (admin account) and add `/srv/data/Videos`
  as a library.
- Plex is gone: `plex-media-server` was dropped from the declaration and is
  uninstalled. It never had libraries configured.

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
- Firewall: UFW allows TCP 445 and UDP 5353 (mDNS) from `10.0.1.0/24`, so
  clients can use `smb://prometheus.local/data` instead of an IP
- Caution: the share exposes the whole HDD, including `snapper-backup/` and
  `home-snapper-backup/`. Anyone with the SMB credentials can delete backups.

---

## Pending Setup

### Jellyfin

- [ ] Finish the web wizard and create the admin account
- [ ] Add `/srv/data/Videos` as a library — it is still empty, media to be copied

### Gaming

- [ ] Configure Lutris library at `/fast_games/lutris` (Steam already uses
      `/fast_games/SteamLibrary`)

### Nice to have

- [ ] bigkis plans `add` forever for packages that are installed as dependencies
      (it wants them explicit but installs with `--needed`, so the plan never
      converges). `pacman -D --asexplicit` clears it until the plugin changes
- [ ] Split `scripts/setup/` into shared / macOS / Arch so macOS-only steps stop
      running (and no-oping) on Arch

---

## Explicitly out of scope

No drive pool and no replacement for the old NAS role: no mergerfs, no SnapRAID,
no parity. The HDD (`sda1`) stays a single bulk disk for snapper backups and
general storage. Sharing `/srv/data` over SMB with mDNS discovery, and serving
Jellyfin from it, are deliberate and narrow exceptions — not a return to NAS
duties.
