#!/bin/bash
# AuraOS Real Distro Build Script
# Debian 13 "trixie" (amd64) - hybrid BIOS+UEFI ISO
# Target: 64-bit PCs (Core 2 Duo and newer), low-RAM systems, MacBook late 2008.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DISTRO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
BUILD_DIR="/tmp/auraos-build"
# Single source of truth for the version: it names the ISO and every auraos-*
# .deb, so the release tag, the packages and the image always agree.
VERSION="$(cat "${SCRIPT_DIR}/VERSION")"
ISO_OUTPUT="${SCRIPT_DIR}/AuraOS-${VERSION}-amd64.iso"
PKG_DEB_DIR="${SCRIPT_DIR}/build/debs"
RELEASE="trixie"
MIRROR="http://deb.debian.org/debian"

# Extra desktop apps that Debian does not package, taken from upstream and
# pinned by SHA-256 (see step 3a). Hypnotix, the IPTV player, lives in the
# Linux Mint repository; circle-flags-svg is its only dependency Debian lacks.
#
# The canonical host (packages.linuxmint.com) has been observed to time out
# from CI runners, so the same files are also fetched from public Linux Mint
# mirrors. Their content is byte-identical to the canonical one (verified), so
# the SHA-256 pins below stay valid; the sources are tried in order until one
# answers.
HYPNOTIX_DEB_PATH="pool/main/h/hypnotix/hypnotix_5.13_all.deb"
HYPNOTIX_DEB_SHA256="8f3c8ec144f3cd7287ba0c8c71695b4505f734debd7d63a4cc1b9be2360e53f2"
CIRCLE_FLAGS_DEB_PATH="pool/main/c/circle-flags/circle-flags-svg_2.7.0_all.deb"
CIRCLE_FLAGS_DEB_SHA256="69eb7cd284ab229b004a36a01404ff9dd4536c30fa4207f453eeebaa545bfade"
LINUXMINT_BASES=(
    # The canonical host (packages.linuxmint.com) is deliberately listed LAST:
    # from GitHub runners its connect attempts are dropped and curl only gives
    # up after the connect timeout (~51 s per package), while this mirror
    # answers instantly and serves byte-identical files. Trying the fast mirror
    # first removes that dead wait; the canonical host stays as a fallback.
    "https://muug.ca/mirror/linuxmint/packages"
    "https://ftp.acc.umu.se/mirror/linuxmint.com/packages"
    "https://mirror.freedif.org/LinuxMint/packages"
    "https://packages.linuxmint.com"
)

if [ "${EUID}" -ne 0 ]; then
    echo "Please run as root: sudo $0"
    exit 1
fi

echo "=== AuraOS Real Distro Build ==="
echo "Base:    Debian ${RELEASE} (amd64)"
echo "Version: ${VERSION}"
echo "Desktop: LXQt"
echo "Target:  64-bit PCs, low-RAM systems, MacBook late 2008"
echo ""

# Step 0: build the auraos-* Debian packages.
# These are installed into the rootfs in step 3 (instead of copying a raw
# overlay) so every AuraOS file is owned by a real package. That is what lets an
# installed system receive updates to them with "apt upgrade" from the AuraOS
# repository, rather than needing a whole new ISO.
echo "[0/6] Building AuraOS packages (auraos-*)..."
bash "${SCRIPT_DIR}/packaging/build-packages.sh"

# Clean previous build
rm -rf "${BUILD_DIR}"
mkdir -p "${BUILD_DIR}"

# Run a command, capturing its output to a log file. On failure, surface the
# decisive lines of that log as GitHub ::error:: annotations. The raw job log is
# not readable without repo-admin rights, and these steps fail with terse exit
# codes (e.g. xorriso's "SORRY 32"), so the annotation is the only feedback loop.
#
# GitHub keeps only the first ~10 annotations per step, so we must NOT dump the
# whole tail (the error those tools print last would be truncated away). We emit
# the high-signal severity lines first, then a few final lines as context.
run_logged() {
    local label="$1" log="$2"; shift 2
    local rc=0
    "$@" >"${log}" 2>&1 || rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "::error::${label} failed (rc=${rc})"
        grep -iE 'sorry|failure|mishap|fatal|error|cannot|invalid|unable|no such|not found|does not exist|too big|too small|overlap' "${log}" \
            | tail -n 6 | while IFS= read -r l; do echo "::error:: ${label}: ${l}"; done
        tail -n 3 "${log}" | while IFS= read -r l; do echo "::error:: ${label} (last): ${l}"; done
    fi
    return "${rc}"
}

# Step 1: Create rootfs with debootstrap
echo "[1/6] Creating root filesystem with debootstrap..."
debootstrap --arch=amd64 --variant=minbase \
    --include="systemd,systemd-sysv,dbus,udev,linux-image-amd64,linux-headers-amd64,locales,ca-certificates,apt-utils" \
    "${RELEASE}" "${BUILD_DIR}/rootfs" "${MIRROR}"

# Step 2: Copy AuraOS configuration
echo "[2/6] Copying AuraOS configuration..."
mkdir -p "${BUILD_DIR}/rootfs/usr/share/auraos/packages"
cp -r "${SCRIPT_DIR}/debian/etc" "${BUILD_DIR}/rootfs/"
cp -r "${SCRIPT_DIR}/debian/boot" "${BUILD_DIR}/rootfs/"
if [ -d "${SCRIPT_DIR}/debian/usr" ]; then
    cp -r "${SCRIPT_DIR}/debian/usr" "${BUILD_DIR}/rootfs/"
fi
cp "${SCRIPT_DIR}/packages/base.list" "${BUILD_DIR}/rootfs/usr/share/auraos/packages/base.list"

# Stage the auraos-* packages (built in step 0) inside the rootfs so step 3 can
# install them; the chroot cannot see ${SCRIPT_DIR}.
if ! ls "${PKG_DEB_DIR}"/*.deb >/dev/null 2>&1; then
    echo "ERROR: no auraos-*.deb found in ${PKG_DEB_DIR} (step 0 did not run?)"
    exit 1
fi
mkdir -p "${BUILD_DIR}/rootfs/tmp/auraos-debs"
cp "${PKG_DEB_DIR}"/*.deb "${BUILD_DIR}/rootfs/tmp/auraos-debs/"

# Bind the host pseudo-filesystems into the chroot. Post-install scripts
# (systemd-tmpfiles, udev, grub, ...) require /proc, /sys and /dev; without them
# apt's configuration phase aborts in a bare chroot (exit code 100).
ROOTFS="${BUILD_DIR}/rootfs"
mkdir -p "${ROOTFS}/proc" "${ROOTFS}/sys" "${ROOTFS}/dev" "${ROOTFS}/dev/pts"
cleanup_mounts() {
    umount "${ROOTFS}/dev/pts" 2>/dev/null || true
    umount "${ROOTFS}/dev"     2>/dev/null || true
    umount "${ROOTFS}/sys"     2>/dev/null || true
    umount "${ROOTFS}/proc"    2>/dev/null || true
}
trap cleanup_mounts EXIT
mount -t proc proc "${ROOTFS}/proc"
mount -t sysfs sysfs "${ROOTFS}/sys"
mount --bind /dev "${ROOTFS}/dev"
mount --bind /dev/pts "${ROOTFS}/dev/pts"

# Step 3: Install packages listed in base.list
echo "[3/6] Installing packages (this can take a while)..."
# NOTE: everything up to the closing quote below is ONE double-quoted shell
# string. A bare double quote in it - even inside a comment - closes the string
# early, so the chroot silently runs only the lines before it and still exits 0.
# That exact mistake shipped a build with no auraos-* packages installed, and
# "bash -n" cannot detect it. Rule for every chroot block here: use \" for a
# literal double quote and \$ for a literal dollar sign; never a bare " .
chroot "${BUILD_DIR}/rootfs" /bin/bash -c "
    set -e
    export DEBIAN_FRONTEND=noninteractive

    # Refuse every service start/restart inside the build chroot. Without this,
    # post-install scripts that call invoke-rc.d / deb-systemd-invoke try to
    # start daemons in an environment with no init, which fails the dpkg
    # configure phase and aborts apt with exit code 100. policy-rc.d exit 101 is
    # the standard debootstrap convention meaning \"this action is not allowed\".
    printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d
    chmod +x /usr/sbin/policy-rc.d

    # Pre-answer debconf questions so noninteractive installs cannot stall or
    # abort. Guarded: a missing debconf tool must not abort the build.
    if command -v debconf-set-selections >/dev/null 2>&1; then
        printf '%s\n' \
            'grub-pc grub-pc/install_devices_empty boolean true' \
            'locales locales/default_environment_locale select en_US.UTF-8' \
            'keyboard-configuration keyboard-configuration/layoutcode string it' \
            'keyboard-configuration keyboard-configuration/modelcode string pc105' \
            | debconf-set-selections
    fi

    apt-get update

    # 1) Kernel (and headers) FIRST, in their own transaction. The linux-image
    #    postinst runs every hook in /etc/kernel/postinst.d/. If grub-common is
    #    already installed, its zz-update-grub hook runs update-grub ->
    #    grub-mkconfig/grub-probe, which cannot resolve a device for / inside the
    #    build chroot and aborts the kernel postinst (apt exit code 100).
    #    Configuring the kernel before GRUB exists avoids that entirely.
    # Keep our pre-seeded configuration files (e.g. /etc/lightdm/lightdm.conf
    # shipped in debian/etc) instead of prompting when a package ships its own
    # version. In noninteractive mode the dpkg conffile prompt has no stdin and
    # aborts with \"lightdm.conf (Y/I/N/O/D/Z) [default=N] ?\" -> apt exit 100.
    DPOPT=\"-o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold\"
    rc=0
    apt-get install -y \$DPOPT linux-image-amd64 linux-headers-amd64 > /tmp/apt-kernel.log 2>&1 || rc=\$?
    if [ \"\$rc\" -ne 0 ]; then
        echo \"::error::apt kernel install FAILED (rc=\$rc)\"
        grep -inE 'dpkg: error|run-parts|subprocess returned error|Errors were encountered|cannot find|not mounted|No space left' /tmp/apt-kernel.log | tail -n 8 | while IFS= read -r l; do echo \"::error::apt: \$l\"; done
        exit \"\$rc\"
    fi

    # 2) Everything else in base.list (the kernel packages are already handled).
    PKGS=\$(grep -v '^#' /usr/share/auraos/packages/base.list | grep -vE '^[[:space:]]*\$|^linux-(image|headers)-amd64\$' | tr '\n' ' ')
    rc=0
    apt-get install -y \$DPOPT \$PKGS > /tmp/apt-base.log 2>&1 || rc=\$?
    if [ \"\$rc\" -ne 0 ]; then
        echo \"::error::apt base.list install FAILED (rc=\$rc)\"
        grep -inE 'dpkg: error|run-parts|subprocess returned error|Errors were encountered|cannot find|not mounted|No space left' /tmp/apt-base.log | tail -n 8 | while IFS= read -r l; do echo \"::error::apt: \$l\"; done
        exit \"\$rc\"
    fi
    apt-get install -y \$DPOPT squashfs-tools live-boot live-config

    # AuraOS's own packages (auraos-*), built in step 0 and staged under /tmp.
    # Installing them here - instead of copying a raw overlay - makes every
    # AuraOS file owned by a real package, which is what lets an installed system
    # later update them with apt upgrade from the AuraOS repository. Their
    # dependencies come from base.list (installed just above) and are resolved
    # from the Debian mirror, so the local .debs install cleanly.
    rc=0
    apt-get install -y \$DPOPT /tmp/auraos-debs/*.deb > /tmp/apt-auraos.log 2>&1 || rc=\$?
    if [ \"\$rc\" -ne 0 ]; then
        echo \"::error::apt auraos-* install FAILED (rc=\$rc)\"
        grep -inE 'dpkg: error|subprocess returned error|Errors were encountered|unmet dependenc|trying to overwrite|no installation candidate' /tmp/apt-auraos.log | tail -n 8 | while IFS= read -r l; do echo \"::error::apt: \$l\"; done
        exit \"\$rc\"
    fi
    rm -rf /tmp/auraos-debs

    # Remove xscreensaver. It is only a *Recommends* of the lxqt metapackage,
    # so purging it is clean (nothing Depends on it, the metapackage is not
    # cascaded away). AuraOS ships its own branded locker instead - i3lock
    # drawn by xss-lock, see the overlay autostart - and dropping the
    # xscreensaver engine also removes the \"xscreensaver 2024, v6.09\" unlock
    # dialog that was showing on the lock screen.
    apt-get purge -y 'xscreensaver*' || true

    apt-get clean
    rm -rf /var/lib/apt/lists/*
"

# Guard: the auraos-* packages must actually own their files in the rootfs. A
# silently truncated chroot script (see the NOTE before step 3) or a failed
# install would otherwise only surface much later as a cryptic
# "chmod: cannot access '.../auraos-firmware-setup.sh'".
for rel in usr/local/bin/auraos-firmware-setup.sh usr/local/bin/auraos-postinstall.sh; do
    if [ ! -f "${ROOTFS}/${rel}" ]; then
        echo "::error::auraos-system was not installed into the rootfs (missing ${rel})"
        exit 1
    fi
done
if ! chroot "${ROOTFS}" dpkg -s auraos-system >/dev/null 2>&1; then
    echo "::error::auraos-system is not registered with dpkg inside the rootfs"
    exit 1
fi

# Step 3a: Install the extra desktop apps Debian does not package (Hypnotix).
#
# Hypnotix (the IPTV player) only exists in the Linux Mint repository, and its
# one dependency Debian lacks (circle-flags-svg) comes from there too. Both are
# pinned by SHA-256 declared at the top of this script: a checksum mismatch
# rejects the file rather than installing a tampered/unexpected package. The
# .debs are fetched on the host (which has curl + network) and installed inside
# the chroot, whose base.list dependencies are already satisfied, so the install
# works offline.
#
# This step is best-effort on purpose: Hypnotix is a bonus app, and a mirror
# being unreachable must never stop us from producing a bootable ISO. If a
# package cannot be fetched from any source we warn and carry on, and the ISO is
# built without it (the rest of the desktop and the installer are unaffected).
echo "[3/6] Installing extra desktop apps (Hypnotix)..."
EXTRA_DEB_DIR="${BUILD_DIR}/extra-debs"
mkdir -p "${EXTRA_DEB_DIR}"

# Fetch one pinned package, trying every Linux Mint source in turn and reusing a
# previously downloaded copy when it still matches the hash.
fetch_verified() {
    local path="$1" sha="$2" name dest base
    name="$(basename "${path}")"
    dest="${EXTRA_DEB_DIR}/${name}"
    if [ -f "${dest}" ] && echo "${sha}  ${dest}" | sha256sum -c - >/dev/null 2>&1; then
        echo "  ${name}: using cached copy"
        return 0
    fi
    rm -f "${dest}"
    for base in "${LINUXMINT_BASES[@]}"; do
        echo "  ${name}: trying ${base}"
        if curl -fsSL --connect-timeout 15 --max-time 300 --retry 2 --retry-delay 3 \
                -o "${dest}.part" "${base}/${path}"; then
            if echo "${sha}  ${dest}.part" | sha256sum -c - >/dev/null 2>&1; then
                mv "${dest}.part" "${dest}"
                return 0
            fi
            echo "::warning::checksum mismatch for ${name} from ${base}; trying next source"
            rm -f "${dest}.part"
        else
            echo "::warning::could not download ${name} from ${base}; trying next source"
        fi
    done
    return 1
}

EXTRA_OK=1
fetch_verified "${HYPNOTIX_DEB_PATH}"     "${HYPNOTIX_DEB_SHA256}"      || EXTRA_OK=0
fetch_verified "${CIRCLE_FLAGS_DEB_PATH}" "${CIRCLE_FLAGS_DEB_SHA256}" || EXTRA_OK=0

if [ "${EXTRA_OK}" -eq 1 ]; then
    # The chroot cannot see ${BUILD_DIR}, so stage the packages under its /tmp.
    mkdir -p "${ROOTFS}/tmp/auraos-extra"
    cp "${EXTRA_DEB_DIR}/"*.deb "${ROOTFS}/tmp/auraos-extra/"
    chroot "${ROOTFS}" /bin/bash -c "
        set -e
        export DEBIAN_FRONTEND=noninteractive
        rc=0
        apt-get install -y /tmp/auraos-extra/*.deb > /tmp/apt-extra.log 2>&1 || rc=\$?
        if [ \"\$rc\" -ne 0 ]; then
            echo \"::error::apt extra packages install FAILED (rc=\$rc)\"
            grep -inE 'dpkg: error|subprocess returned error|Errors were encountered|unmet dependenc|not going to be installed|no installation candidate' /tmp/apt-extra.log | tail -n 8 | while IFS= read -r l; do echo \"::error::apt: \$l\"; done
            exit \"\$rc\"
        fi
        rm -rf /tmp/auraos-extra
        apt-get clean
    "
else
    echo "::warning::Hypnotix packages could not be fetched from any source; building the ISO without them."
fi

# Step 3b: Apply AuraOS branding.
# Runs AFTER the package install (step 3) so our files win over the
# package-provided defaults, and BEFORE initramfs generation (step 4) and the
# user creation (step 5), so the Plymouth theme lands in the initramfs and the
# live user inherits the branded /etc/skel.
echo "[3/6] Applying AuraOS branding..."

# Re-assert AuraOS configuration in case a package shipped its own version.
cp -r "${SCRIPT_DIR}/debian/etc/." "${ROOTFS}/etc/"
if [ -d "${SCRIPT_DIR}/debian/usr" ]; then
    cp -r "${SCRIPT_DIR}/debian/usr/." "${ROOTFS}/usr/"
fi

# Branding overlay (os-release, LightDM, Calamares, Plymouth, wallpaper).
cp -a "${SCRIPT_DIR}/branding/overlay/." "${ROOTFS}/"

# Calamares branding images. These live under /etc/calamares, which the
# calamares-settings-debian package also owns, so they cannot be shipped by an
# AuraOS package (dpkg forbids two packages owning the same path) and are
# installed here instead. Everything else visual (logo, wallpaper, lock screen,
# plymouth, desktop themes, the "auraos" icon) now comes from the
# auraos-branding package installed in step 3.
for pair in \
    "branding/calamares/debian-logo.png:etc/calamares/branding/debian/debian-logo.png" \
    "branding/calamares/welcome.png:etc/calamares/branding/debian/welcome.png" \
    "branding/calamares/slide1.png:etc/calamares/branding/debian/slide1.png"; do
    install -Dm644 "${SCRIPT_DIR}/${pair%%:*}" "${ROOTFS}/${pair##*:}"
done

# ImageMagick's "display" launcher is titled "ImageMagick (color depth=Q16)"
# (the name carries the build's quantum depth) and that is what shows next to
# the icon in the menu. Normalise it to a clean "ImageMagick". The glob is
# version-agnostic: display-im6.q16.desktop today, display-imX.Y tomorrow.
for d in "${ROOTFS}"/usr/share/applications/display-im*.desktop; do
    [ -f "${d}" ] || continue
    sed -i -E 's/^Name=ImageMagick.*/Name=ImageMagick/' "${d}"
done

# Rebrand the visible session name: the LightDM greeter shows the session's
# Name field, which upstream LXQt sets to "LXQt". Rename the *display* name to
# AuraOS only. The file name stays lxqt.desktop (which lightdm.conf's
# user-session=lxqt points at), so the login itself is unaffected.
if [ -f "${ROOTFS}/usr/share/xsessions/lxqt.desktop" ]; then
    sed -i 's/^Name=.*/Name=AuraOS/' "${ROOTFS}/usr/share/xsessions/lxqt.desktop"
fi

# Scripts that must be executable. Their mode is not guaranteed by the source
# tree or by the copy above, and a non-executable installer launcher is exactly
# the "Installa AuraOS does nothing" bug we are fixing here.
chmod 0755 "${ROOTFS}/usr/bin/auraos-installer"
chmod 0755 "${ROOTFS}/usr/local/bin/auraos-firmware-setup.sh"
chmod 0755 "${ROOTFS}/usr/local/bin/auraos-postinstall.sh"
# The desktop launcher lives in /etc/skel so every new user gets it, and LXQt
# (like Xfce) refuses to start a launcher that is not marked executable.
if [ -f "${ROOTFS}/etc/skel/Desktop/auraos-installer.desktop" ]; then
    chmod 0755 "${ROOTFS}/etc/skel/Desktop/auraos-installer.desktop"
fi

# /etc/os-release must be the canonical symlink to /usr/lib/os-release.
ln -sf ../usr/lib/os-release "${ROOTFS}/etc/os-release"

# Step 4: Regenerate initramfs with live boot support
echo "[4/6] Regenerating initramfs..."
chroot "${BUILD_DIR}/rootfs" /bin/bash -c "
    export DEBIAN_FRONTEND=noninteractive
    mkdir -p /etc/initramfs-tools/conf.d
    for m in squashfs loop; do
        grep -qx \"\$m\" /etc/initramfs-tools/modules 2>/dev/null || echo \"\$m\" >> /etc/initramfs-tools/modules
    done
    echo 'RESUME=none' > /etc/initramfs-tools/conf.d/resume
    update-initramfs -c -k all
"

# Step 5: Configure the system
echo "[5/6] Configuring system..."
chroot "${BUILD_DIR}/rootfs" /bin/bash -c "
    export DEBIAN_FRONTEND=noninteractive

    # Groups referenced by useradd
    groupadd -f netdev
    groupadd -f audio
    groupadd -f video
    groupadd -f plugdev

    # Create the user only if it does not already exist
    if ! id -u auraos >/dev/null 2>&1; then
        useradd -m -s /bin/bash -G sudo,netdev,audio,video,plugdev auraos
        printf '%s\n' 'auraos:auraos' | chpasswd
    fi

    # Timezone / hostname / hosts
    ln -sf /usr/share/zoneinfo/Europe/Rome /etc/localtime
    echo 'Europe/Rome' > /etc/timezone
    echo 'auraos' > /etc/hostname

    cat > /etc/hosts << 'HOSTSEOF'
127.0.0.1       localhost
127.0.1.1       auraos.localdomain auraos
::1             localhost ip6-localhost ip6-loopback
ff02::1         ip6-allnodes
ff02::2         ip6-allrouters
HOSTSEOF

    # Locales
    if command -v locale-gen >/dev/null 2>&1; then
        sed -i 's/^# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen || true
        sed -i 's/^# *it_IT.UTF-8 UTF-8/it_IT.UTF-8 UTF-8/' /etc/locale.gen || true
        locale-gen || true
    fi
    command -v update-locale >/dev/null 2>&1 && update-locale LANG=en_US.UTF-8 || true

    # Mark this rootfs as the AuraOS live system
    touch /etc/auraos-live

    # sudoers drop-in must have strict permissions
    if [ -f /etc/sudoers.d/auraos-installer ]; then
        chmod 0440 /etc/sudoers.d/auraos-installer
    fi

    # Enable services only if unit files exist
    enable_if_present() {
        if command -v systemctl >/dev/null 2>&1; then
            if [ -f /lib/systemd/system/\$1 ] || [ -f /usr/lib/systemd/system/\$1 ]; then
                systemctl enable \$1 || true
            fi
        fi
    }
    enable_if_present NetworkManager.service
    enable_if_present lightdm.service
    enable_if_present tlp.service
    enable_if_present thermald.service
    # zram compressed swap: essential on the 2 GB target machines. The unit is
    # shipped by zram-tools and reads /etc/default/zramswap (see distro/debian/etc).
    enable_if_present zramswap.service
    # One-shot first-boot service (AuraOS overlay) that installs any firmware the
    # image is missing via isenkram, so Wi-Fi/GPU work on the installed system.
    enable_if_present auraos-firmware.service
    # One-shot first-boot service (AuraOS overlay) that removes the live
    # installer launchers from the installed system and drops the backup icon.
    enable_if_present auraos-postinstall.service

    # lxqt may pull in SDDM (through its theme package); make sure LightDM is
    # the only active display manager so the greeter and autologin config apply.
    if [ -f /lib/systemd/system/sddm.service ] || [ -f /usr/lib/systemd/system/sddm.service ]; then
        systemctl disable sddm.service || true
    fi
    systemctl enable lightdm.service || true

    # Final marker: proves this whole block ran to the end. If a bare double
    # quote truncated the script (see the NOTE before step 3) this file is
    # absent and the host-side check below fails with a clear message.
    touch /etc/auraos-configured
"

# Same guard as after step 3: the configuration block above must have run to the
# end, otherwise the image would boot without a user account or a login manager.
if [ ! -f "${ROOTFS}/etc/auraos-configured" ]; then
    echo "::error::system configuration step was truncated (/etc/auraos-configured missing)"
    exit 1
fi

# The chroot pseudo-filesystems must be unmounted before squashing the rootfs.
cleanup_mounts
trap - EXIT

# Build squashfs.
# -Xbcj x86 applies the x86 BCJ branch-conversion filter before xz, which makes
# the compressed image noticeably smaller on executable-heavy trees like a full
# desktop rootfs (a few percent, i.e. the margin that keeps the ISO under
# GitHub's 2 GiB release-asset limit); -b 1M uses a larger block for a slightly
# better ratio. Neither changes the unpacked content in any way.
echo "[5/6] Building squashfs..."
run_logged "mksquashfs" /tmp/mksquashfs.log \
    mksquashfs "${BUILD_DIR}/rootfs" "${BUILD_DIR}/filesystem.squashfs" \
    -comp xz -Xbcj x86 -b 1M -noappend

# Step 6: Create hybrid BIOS+UEFI ISO.
#
# The ISO is assembled by hand with xorriso instead of with grub-mkrescue.
# Reason: grub-mkrescue builds the EFI System Partition as a 2.88 MB FAT12
# image (verified in the produced ISO: OEM "MTOO4049", the string "FAT12" at
# offset 0x36, 1 KB clusters). The firmware of older Intel Macs - the MacBook
# late 2008 we target - cannot read a FAT12 ESP and stalls on a black screen,
# while newer Macs and PCs boot the very same image. The UEFI specification
# requires the ESP to be FAT16 or FAT32, so we build our own FAT16 image and
# assemble the hybrid ISO ourselves. The GRUB core images (BIOS El Torito core
# + EFI binaries) are still produced by grub-mkimage, i.e. exactly what
# grub-mkrescue runs internally.
echo "[6/6] Creating hybrid ISO..."
ISO_DIR="${BUILD_DIR}/iso"
mkdir -p "${ISO_DIR}/boot/grub/i386-pc" "${ISO_DIR}/boot/grub/x86_64-efi" \
    "${ISO_DIR}/boot/grub/fonts" "${ISO_DIR}/boot/grub/themes/auraos" "${ISO_DIR}/live"

# AuraOS GRUB theme (also embedded in the boot images below).
cp "${SCRIPT_DIR}/branding/grub/theme.txt" "${ISO_DIR}/boot/grub/themes/auraos/theme.txt"
cp "${SCRIPT_DIR}/branding/grub-background.png" "${ISO_DIR}/boot/grub/themes/auraos/background.png"
if [ -f /usr/share/grub/unicode.pf2 ]; then
    cp /usr/share/grub/unicode.pf2 "${ISO_DIR}/boot/grub/fonts/unicode.pf2"
fi

# Large "professional" menu font referenced by branding/grub/theme.txt as
# "AuraOS Menu". Generated here from a TrueType font so the family name the
# theme asks for always exists; grub-mkfont is shipped by grub-common. If no
# font can be produced the theme falls back to the bundled Unifont above, so
# the menu stays readable either way.
FONT_SRC=""
for f in \
    /usr/share/fonts/truetype/dejavu/DejaVuSans.ttf \
    /usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf \
    /usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf; do
    if [ -f "${f}" ]; then
        FONT_SRC="${f}"
        break
    fi
done
if [ -n "${FONT_SRC}" ] && command -v grub-mkfont >/dev/null 2>&1; then
    if ! grub-mkfont -s 32 -o "${ISO_DIR}/boot/grub/fonts/auraos.pf2" \
            -n "AuraOS Menu" "${FONT_SRC}"; then
        echo "WARNING: grub-mkfont failed; the menu falls back to Unifont"
    fi
else
    echo "WARNING: no TrueType font (or grub-mkfont) available; the menu falls back to Unifont"
fi

shopt -s nullglob
vmlinuz=( "${BUILD_DIR}/rootfs/boot"/vmlinuz-* )
initrd=( "${BUILD_DIR}/rootfs/boot"/initrd.img-* )
shopt -u nullglob

if [ "${#vmlinuz[@]}" -eq 0 ] || [ "${#initrd[@]}" -eq 0 ]; then
    echo "ERROR: no kernel/initramfs found in ${BUILD_DIR}/rootfs/boot"
    exit 1
fi

cp "${vmlinuz[0]}" "${ISO_DIR}/live/vmlinuz"
cp "${initrd[0]}" "${ISO_DIR}/live/initrd.img"
cp "${BUILD_DIR}/filesystem.squashfs" "${ISO_DIR}/live/"
cp "${SCRIPT_DIR}/boot/grub/grub.cfg" "${ISO_DIR}/boot/grub/grub.cfg"

# The GRUB toolchain is taken from the target rootfs (Debian trixie, GRUB 2.12),
# NOT from the build host (the CI runner is Ubuntu with GRUB 2.14). GRUB 2.14
# removed the UGA video driver (efi_uga): the MacBook late 2008 is an EFI 1.10
# machine with no GOP, so it can only draw through UGA. Building the EFI core
# from the host's modules therefore produced a BOOTX64.EFI with no usable video
# backend - a black screen on that Mac - while newer GOP Macs kept booting.
# trixie's GRUB 2.12 still ships efi_uga for x86_64-efi (Debian bug #1146562) and
# base.list installs grub-*-bin in the rootfs, so every GRUB artifact is taken
# from there. The resulting image carries both efi_gop (newer Macs/PCs) and
# efi_uga (old Apple EFI), so one ISO boots everywhere.
GRUB_LIB="${ROOTFS}/usr/lib/grub"

# GRUB modules for the "insmod" lines in /boot/grub/grub.cfg.
cp -r "${GRUB_LIB}/i386-pc/"*    "${ISO_DIR}/boot/grub/i386-pc/"
cp -r "${GRUB_LIB}/x86_64-efi/"* "${ISO_DIR}/boot/grub/x86_64-efi/"

# Embedded "early config" compiled into every GRUB core. It finds the live media
# by the one payload file only AuraOS ships, then points the prefix at the ISO's
# /boot/grub so the "normal" module loads our menu and can insmod the modules
# from the ISO. This is the same search-then-set-prefix idiom grub-install uses.
EARLY_CFG="${BUILD_DIR}/grub-early.cfg"
cat > "${EARLY_CFG}" <<'EOF'
search --no-floppy --set=root --file /live/vmlinuz
set prefix=($root)/boot/grub
EOF

# grub-mkimage runs inside the rootfs chroot (see below) and cannot see
# ${BUILD_DIR}, so stage a copy of the early config under the rootfs /tmp.
mkdir -p "${ROOTFS}/tmp"
cp "${EARLY_CFG}" "${ROOTFS}/tmp/auraos-grub-early.cfg"

# Run grub-mkimage with the GRUB *from the target rootfs* (GRUB_LIB above), so
# the core image and the .mod files it links are always the same version and
# always the ones Debian trixie ships. The output is staged under the rootfs
# /tmp because the chroot cannot write to ${BUILD_DIR}.
grub_mkimage() {
    local out="$1"; shift
    local staged="/tmp/auraos-mkimage.out"
    rm -f "${ROOTFS}${staged}"
    chroot "${ROOTFS}" grub-mkimage -o "${staged}" "$@"
    mv "${ROOTFS}${staged}" "${out}"
}

# Keep only the requested modules that actually exist for the target: the module
# sets differ per target, and asking grub-mkimage for a module that is not
# installed aborts the whole build ("cannot open .../X.mod: No such file or
# directory"). "all_video" already pulls in every video driver the target
# provides, so an absent one is harmless instead of fatal. Modules are resolved
# against the rootfs GRUB, never the host's.
grub_modules() {
    local dir="$1"; shift
    local m out=""
    for m in "$@"; do
        if [ -f "${dir}/${m}.mod" ]; then
            out="${out} ${m}"
        fi
    done
    printf '%s' "${out}"
}

# --- BIOS El Torito core image (loaded by the PC-BIOS CD/USB boot emulation on
# the older PCs). This is the call grub-mkrescue makes internally:
#   grub-mkimage -O i386-pc-eltorito -p /boot/grub -C auto -c <early> <modules>
# -C auto keeps the core far below the i386-pc 480 KB (0x78000) ceiling the
# uncompressed image runs into and embeds the matching decompressor. Video
# modules are deliberately NOT embedded here: /boot/grub/grub.cfg loads them
# from the ISO with "insmod all_video".
BIOS_MODULES="biosdisk iso9660 part_msdos part_gpt fat ext2 normal linux echo test configfile search search_fs_file search_label loopback boot halt reboot"
BIOS_MODULES="$(grub_modules "${GRUB_LIB}/i386-pc" ${BIOS_MODULES})"
grub_mkimage "${BUILD_DIR}/eltorito.img" -O i386-pc-eltorito -C auto \
    -d /usr/lib/grub/i386-pc -p /boot/grub -c /tmp/auraos-grub-early.cfg \
    ${BIOS_MODULES}

# --- UEFI GRUB core images. BOOTX64.EFI covers every target (all Macs from late
# 2008 on and all 64-bit PCs); BOOTIA32.EFI is a fallback for the rare 32-bit-EFI
# machines and is produced best-effort. "efi_gop" + "efi_uga" + "all_video"
# together give the core a video backend on both GOP (UEFI 2.x) and UGA-only
# (Apple EFI 1.10) firmware, which is what lets one ISO boot a late-2008 MacBook
# and a modern Mac/PC alike.
EFI_MODULES="part_msdos part_gpt fat ext2 iso9660 normal linux echo test configfile search search_fs_file search_label loopback boot halt reboot efi_gop efi_uga all_video font gfxterm png"
EFI_MODULES_X64="$(grub_modules "${GRUB_LIB}/x86_64-efi" ${EFI_MODULES})"

# Hard guard against the exact regression that shipped a black-screen ISO: if
# efi_uga is not embedded, the MacBook late 2008 (UGA-only, no GOP) has no way to
# reach the menu. Fail the build instead of producing the image.
case " ${EFI_MODULES_X64} " in
    *" efi_uga "*) : ;;
    *) echo "::error::efi_uga is missing from the x86_64-efi core: a UGA-only Mac (late 2008) would boot to a black screen. Expected ${GRUB_LIB}/x86_64-efi/efi_uga.mod (Debian trixie's grub-efi-amd64-bin ships it)."; exit 1 ;;
esac

grub_mkimage "${BUILD_DIR}/BOOTX64.EFI" -O x86_64-efi -C auto \
    -d /usr/lib/grub/x86_64-efi -p /boot/grub -c /tmp/auraos-grub-early.cfg \
    ${EFI_MODULES_X64}

if [ -d "${GRUB_LIB}/i386-efi" ]; then
    mkdir -p "${ISO_DIR}/boot/grub/i386-efi"
    cp -r "${GRUB_LIB}/i386-efi/"* "${ISO_DIR}/boot/grub/i386-efi/"
    EFI_MODULES_IA32="$(grub_modules "${GRUB_LIB}/i386-efi" ${EFI_MODULES})"
    grub_mkimage "${BUILD_DIR}/BOOTIA32.EFI" -O i386-efi -C auto \
        -d /usr/lib/grub/i386-efi -p /boot/grub -c /tmp/auraos-grub-early.cfg \
        ${EFI_MODULES_IA32} || echo "WARNING: 32-bit EFI image not built; only 64-bit UEFI is supported"
fi

# EFI System Partition: a plain FAT16 image holding /EFI/BOOT/BOOTX64.EFI.
# FAT16 is deliberate - 16 MiB is far above the FAT12 cluster boundary the Apple
# firmware chokes on, and unlike FAT32 it needs no >32 MB volume to be valid.
ESP_IMG="${BUILD_DIR}/efi.img"
dd if=/dev/zero of="${ESP_IMG}" bs=1M count=16 status=none
mkfs.vfat -F 16 -n AURAOS_EFI "${ESP_IMG}"
mmd -i "${ESP_IMG}" ::EFI ::EFI/BOOT
mcopy -i "${ESP_IMG}" "${BUILD_DIR}/BOOTX64.EFI" ::EFI/BOOT/BOOTX64.EFI
if [ -f "${BUILD_DIR}/BOOTIA32.EFI" ]; then
    mcopy -i "${ESP_IMG}" "${BUILD_DIR}/BOOTIA32.EFI" ::EFI/BOOT/BOOTIA32.EFI
fi

# The El Torito boot images are referenced by their path inside the ISO tree.
cp "${BUILD_DIR}/eltorito.img" "${ISO_DIR}/boot/grub/i386-pc/eltorito.img"
cp "${ESP_IMG}" "${ISO_DIR}/boot/grub/efi.img"

# Assemble the hybrid image: the BIOS El Torito entry, the EFI image promoted to
# the GPT EFI System Partition (--efi-boot-part --efi-boot-image), and a hybrid
# MBR/GPT (--grub2-mbr) so the very same file boots from CD, from a USB stick on
# BIOS machines and from a USB stick on UEFI/EFI machines such as the MacBook.
run_logged "xorriso" /tmp/xorriso.log \
    xorriso -as mkisofs \
    -o "${ISO_OUTPUT}" \
    -r -J -joliet-long -cache-inodes \
    -V "AuraOS" \
    -b boot/grub/i386-pc/eltorito.img \
        -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info \
    --grub2-mbr "${GRUB_LIB}/i386-pc/boot_hybrid.img" \
    --efi-boot boot/grub/efi.img -efi-boot-part --efi-boot-image \
    "${ISO_DIR}"

sha256sum "${ISO_OUTPUT}" > "${ISO_OUTPUT}.sha256"

# Detached GPG signature of the ISO (public-key authenticity, beyond the plain
# checksum). Only produced when a signing key is available: CI imports the
# AuraOS archive key and passes AURAOS_GPG_KEY (its UID). Local builds without a
# key simply skip it and ship the SHA-256 only.
if [ -n "${AURAOS_GPG_KEY:-}" ] && command -v gpg >/dev/null 2>&1; then
    # CI has no controlling TTY, so gpg's default pinentry aborts with
    # "Inappropriate ioctl for device", and plain batch mode then dies with
    # "Sorry, we are in batchmode - can't get input". Loopback mode lets gpg
    # take the passphrase from a file descriptor instead of launching pinentry;
    # allow-loopback-pinentry must be enabled for the agent to accept it.
    #
    # The passphrase is fed through fd 3 rather than --passphrase: gpg treats an
    # empty --passphrase argument as "No passphrase given", which is exactly the
    # failure CI hit. A here-string always ends in a newline, so the empty case
    # still yields one empty passphrase line rather than an EOF.
    gpg_home="$(gpgconf --list-dirs homedir 2>/dev/null || true)"
    [ -n "${gpg_home}" ] || gpg_home="${HOME:-/root}/.gnupg"
    mkdir -p "${gpg_home}"
    if ! grep -qs '^allow-loopback-pinentry' "${gpg_home}/gpg-agent.conf" 2>/dev/null; then
        printf 'allow-loopback-pinentry\n' >> "${gpg_home}/gpg-agent.conf"
        gpgconf --reload gpg-agent >/dev/null 2>&1 || true
    fi
    # Drop any stale/partial signature first: a 0-byte .asc from a previous,
    # failed attempt would otherwise be picked up by the "verify" CI step and
    # fail with the cryptic "verify signatures failed: Unknown system error".
    rm -f "${ISO_OUTPUT}.asc"
    if gpg --batch --yes --pinentry-mode loopback --passphrase-fd 3 \
            --armor --detach-sign \
            --local-user "${AURAOS_GPG_KEY}" \
            -o "${ISO_OUTPUT}.asc" "${ISO_OUTPUT}" \
            3<<<"${AURAOS_GPG_PASSPHRASE:-}" \
            && [ -s "${ISO_OUTPUT}.asc" ]; then
        echo "Signature: ${ISO_OUTPUT}.asc"
    else
        rm -f "${ISO_OUTPUT}.asc"
        echo "::warning::ISO signing failed; only the SHA-256 is available."
    fi
else
    echo "Note: AURAOS_GPG_KEY not set - building without an ISO signature."
fi

echo ""
echo "=== Build Complete ==="
echo "ISO:    ${ISO_OUTPUT}"
echo "SHA256: $(cat "${ISO_OUTPUT}.sha256")"
echo ""
echo "Test in QEMU: qemu-system-x86_64 -cdrom ${ISO_OUTPUT} -m 2G -enable-kvm"
echo "Write to USB: sudo dd if=${ISO_OUTPUT} of=/dev/sdX bs=4M status=progress && sync"
echo ""
