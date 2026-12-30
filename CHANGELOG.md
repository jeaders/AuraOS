# Changelog

All notable changes to AuraOS will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1] - "Steady Boot"

### Changed
- The GRUB boot menu is now **plain text everywhere** (live ISO and installed
  system): the graphical theme (background pixmap + large font) is no longer
  shipped. On Apple EFI 1.10 machines without GOP (MacBook late 2008) the themed
  menu made GRUB reset back to the firmware.
- The system identifies itself as *AuraOS 1.1* (`/etc/os-release`).

### Removed
- `distro/branding/grub/theme.txt` and `distro/branding/grub-background.png`, the
  generated GRUB font, and the `font`/`gfxterm`/`png` modules from the EFI core
  image.

### Fixed
- **MacBook late 2008 boot loop**: `apt upgrade` installing `auraos-system` with
  the graphical GRUB theme broke the boot. `auraos-system 1.2` no longer ships
  the theme and removes any leftover on upgrade.

## [1.0.0] - "First Light"

### Added
- Debian 13 "trixie" amd64 base (64-bit only)
- Linux 6.x kernel with legacy and modern hardware support
- GRUB 2 with a hybrid BIOS + UEFI ISO and *Normal / Safe Mode / Text Mode* entries
- LXQt desktop environment
- systemd init and LightDM display manager with live autologin
- Calamares graphical installer with automatic or manual partitioning
- "Install AuraOS" launcher in the applications menu and on the live desktop
- AuraOS visual identity (gradient logo, wallpaper) across desktop, login and installer
- GRUB, LightDM, Calamares and Plymouth branding
- `/etc/os-release` identifying the system as *AuraOS 1.0*
- WiFi firmware for Broadcom / Apple hardware (`brcm80211`, `b43`)
- Proprietary-safe microcode and GPU drivers (mesa, intel, radeon, nouveau)
- `tlp` and `thermald` for battery and thermal management
- Preinstalled software: Firefox ESR, VLC, MPV, Audacity, FFmpeg, qpdfview
- Heavier apps (LibreOffice, GIMP, Inkscape) left out of the default install to keep the ISO under GitHub's 2 GiB release-asset limit; installable on demand with `sudo apt install`
- Development tools: Git, Vim, Nano, Python 3 + pip, GCC/G++
- Utilities: GParted, Synaptic, Hardinfo, lshw, ncdu, rclone
- GitHub Actions CI/CD and ISO build system
- MIT License

### Changed
- The distribution is now built on Debian 13 with LXQt, replacing the previous Chromium kiosk prototype
- The web desktop is now a **separate product** (PWA/Electron), no longer part of the core distro

### Fixed
- GRUB menu visibility under UEFI (font is embedded so the themed menu renders)
- SDDM/LightDM conflict during the build (LightDM is enforced)
- `/etc/network/interfaces` kept clean to avoid conflicts with NetworkManager
