#!/bin/bash
# Build the AuraOS Debian packages (auraos-*) from the repository sources.
#
# These packages are the *updatable* half of the distribution. The live ISO
# bakes them in, and the very same .deb files are published to the AuraOS APT
# repository (see tools/build-apt-repo.sh) so a system that is already installed
# can receive changes with "apt upgrade" instead of having to reinstall a new
# ISO.
#
# Only AuraOS-namespaced files live here - paths that no Debian package owns -
# which is exactly what lets them be installed and upgraded without a dpkg file
# conflict ("trying to overwrite X, which is also in package Y"). The base-image
# configuration that deliberately overrides a Debian file (/usr/lib/os-release,
# /etc/xdg/lxqt/*, /etc/calamares/*, /etc/lightdm/*, /etc/issue, ...) is *not*
# packaged: it stays in distro/branding/overlay and is copied straight into the
# rootfs by build.sh, because two packages cannot own the same path.
#
# Output: distro/build/debs/auraos-*_<version>_<arch>.deb
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DISTRO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

VERSION="$(cat "${DISTRO_DIR}/VERSION")"
# Per-component versions. The AuraOS components are versioned independently of
# the ISO so a change can reach an already-installed system through
# "apt upgrade" without rebuilding or reinstalling the ISO: the release number
# stays put while the component whose content changed gets a new version. Bump
# only the component you actually modified; leave the others alone.
#
# The keyring is the same idea (a signing-key rotation must arrive even when the
# release number has not changed), so it keeps its own counter.
BRANDING_VERSION="1.1"
# 1.1: the screen locker dependency is now light-locker (the old i3lock +
# xss-lock pair drew no login fields), so an upgraded system pulls it in.
DESKTOP_VERSION="1.1"
# 1.1: the auraos-system package now also carries the base-system configuration
# overlay applied on upgrade (LightDM login, identity, Plymouth).
# 1.2: it no longer restyles GRUB. A graphical boot-menu theme (background
# pixmap + large font) crashes GRUB on Apple EFI 1.10 machines without GOP and
# resets the Mac back to the firmware, so the package now removes any theme it
# had installed and leaves the plain text menu.
# 1.3: the overlay now also replaces the menu entry "About LXQt" with the
# AuraOS About dialog, so the AuraOS credits/technical info win over LXQt's.
# 1.4: the overlay carries the corrected screen lock (LXQt's lock command now
# points at light-locker, which locks through the branded LightDM greeter on
# both manual lock and suspend/resume) and the Fancy Menu footer button opens
# the AuraOS About dialog with the AuraOS logo instead of "About LXQt".
# 1.5: the overlay's system identity is bumped to AuraOS 1.2 (os-release, issue,
# Calamares branding) for the v1.2 release, so an installed system reports the
# same version as the new ISO.
SYSTEM_VERSION="1.5"
UPDATER_VERSION="1.0"
KEYRING_VERSION="1.1"
ARCH="amd64"
MAINTAINER="AuraOS Project <auraos@github.com>"
HOMEPAGE="https://github.com/jeaders/AuraOS"

BUILD_DIR="${DISTRO_DIR}/build"
STAGE="${BUILD_DIR}/pkg-stage"
OUT="${BUILD_DIR}/debs"
BRAND="${DISTRO_DIR}/branding"
PKG_SRC="${SCRIPT_DIR}"

if ! command -v dpkg-deb >/dev/null 2>&1; then
    echo "ERROR: dpkg-deb not found (install the 'dpkg' package)." >&2
    exit 1
fi

# Every run rebuilds all packages from scratch, so any .deb already sitting in
# the output directory is stale - drop it. Otherwise an old version (e.g. a
# previous keyring release) would linger and be picked up by the APT repository
# build, publishing two versions of the same package.
rm -rf "${STAGE}" "${OUT}"
mkdir -p "${STAGE}" "${OUT}"

PKG=""
PKG_VERSION=""

# Start a new package: new_pkg <name> <synopsis> <depends> [version]
new_pkg() {
    local name="$1" desc="$2" depends="$3" version="${4:-${VERSION}}"
    PKG="${STAGE}/${name}"
    PKG_VERSION="${version}"
    rm -rf "${PKG}"
    mkdir -p "${PKG}/DEBIAN"
    {
        echo "Package: ${name}"
        echo "Version: ${version}"
        echo "Architecture: ${ARCH}"
        echo "Maintainer: ${MAINTAINER}"
        echo "Homepage: ${HOMEPAGE}"
        echo "Section: misc"
        echo "Priority: optional"
        [ -n "${depends}" ] && echo "Depends: ${depends}"
        echo "Description: ${desc}"
    } > "${PKG}/DEBIAN/control"
}

# install_file <src> <path-relative-to-/> [mode]
install_file() {
    local src="$1" rel="$2" mode="${3:-0644}"
    install -D -m "${mode}" "${src}" "${PKG}/${rel}"
}

# Drop an already laid-out tree (packaging/<pkg>/root) into the package.
install_root() {
    local srcroot="${PKG_SRC}/$(basename "${PKG}")/root"
    [ -d "${srcroot}" ] || return 0
    cp -a "${srcroot}/." "${PKG}/"
    # Never ship Python bytecode caches that may linger in the source tree.
    find "${PKG}" -name '__pycache__' -type d -prune -exec rm -rf {} + 2>/dev/null || true
    find "${PKG}" -name '*.pyc' -delete 2>/dev/null || true
}

# finish_pkg : normalise permissions, build the .deb and clean the staging tree
finish_pkg() {
    # The source tree may carry umask-dependent modes (e.g. 664); a package must
    # not. Directories 755, regular files 644, anything executable 755.
    find "${PKG}" -type d -exec chmod 0755 {} +
    find "${PKG}" -type f ! -perm -u+x -exec chmod 0644 {} +
    find "${PKG}" -type f -perm -u+x -exec chmod 0755 {} +
    local deb="${OUT}/$(basename "${PKG}")_${PKG_VERSION}_${ARCH}.deb"
    dpkg-deb --root-owner-group --build "${PKG}" "${deb}" >/dev/null
    echo "  built $(basename "${deb}")"
    rm -rf "${PKG}"
}

echo "=== Building AuraOS packages (version ${VERSION}) ==="

# ---------------------------------------------------------------------------
# auraos-branding : logo, wallpaper, lock screen, plymouth, desktop themes
#                   and the "Informazioni su AuraOS" (About) dialog.
#
# The About dialog (auraos-about) ships here because it is part of the AuraOS
# identity. It needs PyQt6, so the package now depends on python3-pyqt6 (the
# same dependency auraos-updater already uses).
# ---------------------------------------------------------------------------
new_pkg "auraos-branding" \
    "AuraOS branding: logo, wallpaper, desktop themes and About dialog" \
    "python3-pyqt6" \
    "${BRANDING_VERSION}"
install_file "${BRAND}/logo.png"      usr/share/auraos/branding/logo.png
install_file "${BRAND}/wallpaper.png" usr/share/auraos/branding/wallpaper.png
install_file "${BRAND}/lock.png"      usr/share/auraos/branding/lock.png
install_file "${BRAND}/logo.png"      usr/share/icons/hicolor/256x256/apps/auraos.png
install_file "${BRAND}/logo.svg"      usr/share/icons/hicolor/scalable/apps/auraos.svg
install_file "${BRAND}/plymouth/logo.png" usr/share/plymouth/themes/auraos/logo.png
install_root
# The About dialog must be executable: the menu entry runs it directly.
chmod 0755 "${PKG}/usr/bin/auraos-about"
finish_pkg

# ---------------------------------------------------------------------------
# auraos-desktop : session integration (screen locker dependency, HiDPI hook)
#
# The screen locker is light-locker's own autostart (shipped by the light-locker
# package), so this package no longer carries an autostart of its own. It only
# Depends on the locker, which is what pulls light-locker onto an *installed*
# system when this package is upgraded: base.list is read only while building
# the ISO, so it alone cannot deliver the locker to an existing install.
# ---------------------------------------------------------------------------
new_pkg "auraos-desktop" \
    "AuraOS desktop session integration (screen locker dependency, HiDPI)" \
    "light-locker" \
    "${DESKTOP_VERSION}"
install_root
finish_pkg

# ---------------------------------------------------------------------------
# auraos-system : first-boot services, automatic security updates, Flathub
#                 *and* the base-system configuration overlay.
#
# The overlay half is what makes the ISO-only branding reachable through APT.
# The files under branding/overlay mirror paths a Debian package already owns
# (/usr/lib/os-release, /etc/lightdm/*, /etc/plymouth/*, /etc/xdg/*, ...): dpkg
# forbids two packages owning the same path, so they cannot be shipped as
# payload. They are shipped under the neutral AuraOS path /usr/share/auraos/config
# instead and copied onto their real destinations by auraos-config-apply, which
# the postinst runs. A change here therefore lands on an installed system with
# "apt upgrade". GRUB is intentionally left alone (see the version note above).
# ---------------------------------------------------------------------------
new_pkg "auraos-system" \
    "AuraOS system integration: first-boot services, security auto-updates and Flathub" \
    "isenkram-cli, unattended-upgrades, flatpak" \
    "${SYSTEM_VERSION}"
install_root
# Stage the base-system overlay. build.sh keeps applying the overlay straight
# into the ISO rootfs; this package is the copy that reaches *already-installed*
# systems.
mkdir -p "${PKG}/usr/share/auraos/config/overlay"
cp -a "${DISTRO_DIR}/branding/overlay/." "${PKG}/usr/share/auraos/config/overlay/"
# The apply script must run: the source tree's mode is not guaranteed
# (build-packages.sh must not depend on the checkout's exec bit).
chmod 0755 "${PKG}/usr/libexec/auraos-config-apply"
# postinst is a dpkg control file (DEBIAN/postinst), not part of the payload.
install -D -m 0755 "${PKG_SRC}/auraos-system/postinst" "${PKG}/DEBIAN/postinst"
finish_pkg

# ---------------------------------------------------------------------------
# auraos-updater : the graphical updater (menu entry "Aggiornamenti AuraOS")
# ---------------------------------------------------------------------------
new_pkg "auraos-updater" \
    "AuraOS graphical updater for system and AuraOS updates" \
    "python3-pyqt6, pkexec, lxqt-policykit, apt" \
    "${UPDATER_VERSION}"
install_file "${BRAND}/logo.png" usr/share/icons/hicolor/256x256/apps/auraos-updater.png
install_root
# The GUI and the privileged helper must be executable: pkexec refuses to run a
# non-executable helper and the menu entry would launch nothing.
chmod 0755 "${PKG}/usr/bin/auraos-updater" "${PKG}/usr/libexec/auraos-updater-helper"
finish_pkg

# ---------------------------------------------------------------------------
# auraos-archive-keyring : the AuraOS APT repository (key + sources.list.d)
#
# Only built when the signing public key is present in the tree (generated by
# tools/auraos-gpg-setup.sh). Without it the ISO simply carries no AuraOS
# repository line, so apt never points at an unverifiable source.
# ---------------------------------------------------------------------------
PUBKEY="${PKG_SRC}/auraos-archive-keyring/auraos-archive-keyring.pub"
if [ -f "${PUBKEY}" ]; then
    new_pkg "auraos-archive-keyring" \
        "GPG key and APT source for the AuraOS package repository" \
        "gnupg" \
        "${KEYRING_VERSION}"
    mkdir -p "${PKG}/usr/share/keyrings"
    gpg --dearmor < "${PUBKEY}" > "${PKG}/usr/share/keyrings/auraos-archive-keyring.gpg"
    install_root
    # Refresh apt's index as soon as the key and the source line are installed,
    # so the AuraOS repository works without a manual "apt update". It is a
    # dpkg control file (DEBIAN/postinst), not part of the payload tree.
    if [ -f "${PKG_SRC}/auraos-archive-keyring/postinst" ]; then
        install -D -m 0755 "${PKG_SRC}/auraos-archive-keyring/postinst" "${PKG}/DEBIAN/postinst"
    fi
    finish_pkg
else
    echo "  (auraos-archive-keyring skipped: no public key yet)"
fi

echo
echo "Packages written to ${OUT}:"
ls -1 "${OUT}"
