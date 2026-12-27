#!/bin/bash
# AuraOS Real Distro Build Script
# Debian 13 "trixie" (amd64) - hybrid BIOS+UEFI ISO
# Target: 64-bit PCs (Core 2 Duo and newer), low-RAM systems, MacBook late 2008.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DISTRO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
BUILD_DIR="/tmp/auraos-build"
ISO_OUTPUT="${SCRIPT_DIR}/AuraOS-1.0-amd64.iso"
RELEASE="trixie"
MIRROR="http://deb.debian.org/debian"

if [ "${EUID}" -ne 0 ]; then
    echo "Please run as root: sudo $0"
    exit 1
fi

echo "=== AuraOS Real Distro Build ==="
echo "Base:    Debian ${RELEASE} (amd64)"
echo "Desktop: LXQt"
echo "Target:  64-bit PCs, low-RAM systems, MacBook late 2008"
echo ""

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
    apt-get clean
    rm -rf /var/lib/apt/lists/*
"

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

# Brand images (single source of truth in distro/branding/).
install -Dm644 "${SCRIPT_DIR}/branding/logo.png" \
    "${ROOTFS}/usr/share/auraos/branding/logo.png"
install -Dm644 "${SCRIPT_DIR}/branding/wallpaper.png" \
    "${ROOTFS}/usr/share/auraos/branding/wallpaper.png"
install -Dm644 "${SCRIPT_DIR}/branding/calamares/debian-logo.png" \
    "${ROOTFS}/etc/calamares/branding/debian/debian-logo.png"
install -Dm644 "${SCRIPT_DIR}/branding/calamares/welcome.png" \
    "${ROOTFS}/etc/calamares/branding/debian/welcome.png"
install -Dm644 "${SCRIPT_DIR}/branding/calamares/slide1.png" \
    "${ROOTFS}/etc/calamares/branding/debian/slide1.png"
install -Dm644 "${SCRIPT_DIR}/branding/plymouth/logo.png" \
    "${ROOTFS}/usr/share/plymouth/themes/auraos/logo.png"

# The "auraos" icon used by the installer launchers must be resolvable from the
# hicolor icon theme, otherwise the desktop/menu falls back to a generic icon.
install -Dm644 "${SCRIPT_DIR}/branding/logo.png" \
    "${ROOTFS}/usr/share/icons/hicolor/256x256/apps/auraos.png"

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

    # lxqt may pull in SDDM (through its theme package); make sure LightDM is
    # the only active display manager so the greeter and autologin config apply.
    if [ -f /lib/systemd/system/sddm.service ] || [ -f /usr/lib/systemd/system/sddm.service ]; then
        systemctl disable sddm.service || true
    fi
    systemctl enable lightdm.service || true
"

# The chroot pseudo-filesystems must be unmounted before squashing the rootfs.
cleanup_mounts
trap - EXIT

# Build squashfs
echo "[5/6] Building squashfs..."
run_logged "mksquashfs" /tmp/mksquashfs.log \
    mksquashfs "${BUILD_DIR}/rootfs" "${BUILD_DIR}/filesystem.squashfs" -comp xz -noappend

# Step 6: Create hybrid BIOS+UEFI ISO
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

cp -r /usr/lib/grub/i386-pc/* "${ISO_DIR}/boot/grub/i386-pc/"
cp -r /usr/lib/grub/x86_64-efi/* "${ISO_DIR}/boot/grub/x86_64-efi/"

# Files embedded into the standalone GRUB images (memdisk). We embed only the
# theme and its background; the font is NOT embedded because unicode.pf2 is
# ~2.4 MB and overflows the i386-pc core image. grub-mkstandalone embeds the
# unicode font by default, so we pass --fonts="" and load the font (plus the
# theme) from the ISO at runtime via the "search" + "loadfont" logic in
# boot/grub/grub.cfg.
GRUB_EMBED=(
    "boot/grub/themes/auraos/theme.txt=${SCRIPT_DIR}/branding/grub/theme.txt"
    "boot/grub/themes/auraos/background.png=${SCRIPT_DIR}/branding/grub-background.png"
)

# grub-mkstandalone pulls in EVERY GRUB module by default, producing a ~2.5 MB
# core image. The BIOS (i386-pc) core must fit in the x86 real-mode window,
# hard-capped at 0x78000 (480 KB), so the default build dies with
# "grub-mkstandalone: error: core image is too big". We therefore whitelist the
# modules we actually need:
#   --install-modules: modules copied into the image's memdisk (loadable at boot)
#   --modules:         modules preloaded directly into the core image itself
# grub-mkimage resolves each module's dependencies automatically via moddep.lst.
# The complete module tree is still copied to /boot/grub/i386-pc/ on the ISO
# (see above), so the insmod calls in boot/grub/grub.cfg can load anything else
# at run time once "search" has pointed root at the ISO.
GRUB_BIOS_INSTALL_MODULES="linux normal iso9660 biosdisk memdisk search search_fs_file search_label tar ls png gfxterm gfxmenu all_video part_msdos part_gpt ext2 loopback fat font"
GRUB_BIOS_CORE_MODULES="linux normal iso9660 biosdisk search search_fs_file part_msdos part_gpt ext2 loopback png gfxterm gfxmenu all_video"

run_logged "grub-mkstandalone(i386-pc)" /tmp/grub-bios.log \
    grub-mkstandalone \
    -O i386-pc \
    -o "${ISO_DIR}/boot/grub/i386-pc/eltorito.img" \
    --fonts="" \
    --locales="" \
    --themes="" \
    --install-modules="${GRUB_BIOS_INSTALL_MODULES}" \
    --modules="${GRUB_BIOS_CORE_MODULES}" \
    "boot/grub/grub.cfg=${SCRIPT_DIR}/boot/grub/grub.cfg" \
    "${GRUB_EMBED[@]}"

run_logged "grub-mkstandalone(x86_64-efi)" /tmp/grub-efi.log \
    grub-mkstandalone \
    -O x86_64-efi \
    -o "${ISO_DIR}/boot/grub/x86_64-efi/efi.img" \
    --fonts="" \
    --locales="" \
    "boot/grub/grub.cfg=${SCRIPT_DIR}/boot/grub/grub.cfg" \
    "${GRUB_EMBED[@]}"

# Build a BIOS+UEFI hybrid ISO exactly the way grub-mkrescue does, so it boots
# both from CD and from a USB stick (the MacBook boots the USB). The external
# "isohybrid" tool cannot be used here: it looks for an ISOLINUX hybrid MBR
# signature that a GRUB-based image does not have and fails with
#   isohybrid: ... boot loader does not have an isolinux.bin hybrid signature
# Instead xorriso embeds GRUB's own hybrid MBR and GPT:
#   --grub2-boot-info                 patch the El Torito image with the boot info table
#   --grub2-mbr                       use grub-pc-bin's boot_hybrid.img as the MBR
#   -efi-boot-part --efi-boot-image   expose the EFI image as a GPT ESP
# --grub2-mbr and -efi-boot-part take *disk* paths (resolved from the current
# working directory), unlike -b/-e which take in-ISO paths.
run_logged "xorriso" /tmp/xorriso.log \
    xorriso -as mkisofs \
    -iso-level 3 \
    -full-iso9660-filenames \
    -volid "AuraOS" \
    -output "${ISO_OUTPUT}" \
    -eltorito-boot boot/grub/i386-pc/eltorito.img \
    -eltorito-catalog boot/grub/i386-pc/boot.catalog \
    -no-emul-boot \
    -boot-load-size 4 \
    -boot-info-table \
    --grub2-boot-info \
    --grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img \
    -eltorito-alt-boot \
    -e boot/grub/x86_64-efi/efi.img \
    -no-emul-boot \
    -efi-boot-part --efi-boot-image \
    "${ISO_DIR}/"

sha256sum "${ISO_OUTPUT}" > "${ISO_OUTPUT}.sha256"

echo ""
echo "=== Build Complete ==="
echo "ISO:    ${ISO_OUTPUT}"
echo "SHA256: $(cat "${ISO_OUTPUT}.sha256")"
echo ""
echo "Test in QEMU: qemu-system-x86_64 -cdrom ${ISO_OUTPUT} -m 2G -enable-kvm"
echo "Write to USB: sudo dd if=${ISO_OUTPUT} of=/dev/sdX bs=4M status=progress && sync"
echo ""
