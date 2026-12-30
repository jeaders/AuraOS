#!/bin/bash
# AuraOS - QEMU smoke test
#
# Boots the AuraOS live ISO and (optionally) a blank virtual disk so you can
# verify that AuraOS starts and installs BEFORE writing it to a real USB stick
# or formatting a real machine.
#
# Usage:
#   tools/qemu-smoke.sh [ISO] [--install] [--boot-installed] [--uefi]
#                       [--ram 2G] [--disk-size 20G] [--reset-disk]
#
# Modes:
#   (default)         Boot the live ISO only. Checks the live boot + desktop.
#   --install         Create/reuse a blank disk and boot the ISO so you can run
#                     Calamares inside the VM and install to /dev/vda.
#   --boot-installed  Boot ONLY the installed virtual disk (no ISO). This is the
#                     definitive check that the installed system starts.
#
# Options:
#   --uefi            Boot in UEFI mode via OVMF (needed for Macs / EFI PCs).
#                     Override firmware with OVMF_CODE=/path OVMF_VARS=/path.
#
# Acceleration is auto-detected (KVM on Linux, HVF on Intel macOS, TCG
# otherwise). Override with QEMU_ACCEL=kvm|hvf|tcg.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

ISO="${REPO_DIR}/distro/AuraOS-$(cat "${REPO_DIR}/distro/VERSION")-amd64.iso"
DISK="${REPO_DIR}/distro/auraos-test.qcow2"
VARS_COPY="${REPO_DIR}/distro/auraos-test-OVMF_VARS.fd"
RAM="2G"
DISK_SIZE="20G"
MODE="live"
RESET_DISK=0
UEFI=0
ACCEL="${QEMU_ACCEL:-}"
OVMF_CODE="${OVMF_CODE:-}"
OVMF_VARS="${OVMF_VARS:-}"

usage() {
    sed -n '2,25p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

# Locate OVMF firmware and print "<CODE> <VARS>".
find_ovmf() {
    if [ -n "${OVMF_CODE}" ] && [ -n "${OVMF_VARS}" ]; then
        if [ -f "${OVMF_CODE}" ] && [ -f "${OVMF_VARS}" ]; then
            echo "${OVMF_CODE} ${OVMF_VARS}"; return 0
        fi
        echo "WARNING: OVMF_CODE/OVMF_VARS were set but not found." >&2
    fi

    local dir code code_name vars_name
    for dir in \
        /usr/share/OVMF /usr/share/ovmf /usr/share/edk2/ovmf \
        /usr/share/edk2/x64 /usr/share/qemu /usr/local/share/qemu; do
        [ -d "${dir}" ] || continue
        while read -r code_name vars_name; do
            code="${dir}/${code_name}"
            if [ -f "${code}" ] && [ -f "${dir}/${vars_name}" ]; then
                echo "${code} ${dir}/${vars_name}"; return 0
            fi
        done <<'EOF'
OVMF_CODE.fd OVMF_VARS.fd
OVMF_CODE_4M.fd OVMF_VARS_4M.fd
EOF
    done

    # Homebrew (macOS): edk2 firmware ships with the qemu formula.
    local brew_prefix
    brew_prefix="$(command -v brew >/dev/null 2>&1 && brew --prefix 2>/dev/null || true)"
    for dir in "${brew_prefix}/share/qemu" /opt/homebrew/share/qemu /usr/local/share/qemu; do
        if [ -f "${dir}/edk2-x86_64-code.fd" ] && [ -f "${dir}/edk2-i386-vars.fd" ]; then
            echo "${dir}/edk2-x86_64-code.fd ${dir}/edk2-i386-vars.fd"; return 0
        fi
    done
    return 1
}

while [ $# -gt 0 ]; do
    case "$1" in
        --install)         MODE="install"; shift ;;
        --boot-installed)  MODE="installed"; shift ;;
        --uefi)            UEFI=1; shift ;;
        --reset-disk)      RESET_DISK=1; shift ;;
        --ram)             RAM="$2"; shift 2 ;;
        --disk-size)       DISK_SIZE="$2"; shift 2 ;;
        -h|--help)         usage; exit 0 ;;
        --*)               echo "Unknown option: $1" >&2; usage; exit 1 ;;
        *)                 ISO="$1"; shift ;;
    esac
done

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
    echo "ERROR: qemu-system-x86_64 not found." >&2
    echo "  macOS:  brew install qemu" >&2
    echo "  Debian: sudo apt-get install qemu-system-x86" >&2
    exit 1
fi

# Pick an accelerator unless the user forced one.
if [ -z "${ACCEL}" ]; then
    case "$(uname -s)/$(uname -m)" in
        Linux/x86_64|Linux/amd64) ACCEL="kvm" ;;
        Darwin/x86_64)            ACCEL="hvf" ;;
        Darwin/arm64)             ACCEL="tcg" ;;  # Apple Silicon: x86 emulation only
        *)                        ACCEL="tcg" ;;
    esac
fi

case "${ACCEL}" in
    kvm) ACCEL_ARGS=(-enable-kvm) ;;
    hvf) ACCEL_ARGS=(-accel hvf) ;;
    tcg) ACCEL_ARGS=(-accel tcg) ;;
    *)   echo "ERROR: unknown QEMU_ACCEL='${ACCEL}' (use kvm|hvf|tcg)" >&2; exit 1 ;;
esac

if [ "${MODE}" != "installed" ] && [ ! -f "${ISO}" ]; then
    echo "ERROR: ISO not found: ${ISO}" >&2
    echo "Build it first (see README) or pass a path: tools/qemu-smoke.sh /path/to.iso" >&2
    exit 1
fi

echo "=== AuraOS QEMU smoke test ==="
echo "Mode:   ${MODE}"
[ "${MODE}" != "installed" ] && echo "ISO:    ${ISO}"
echo "RAM:    ${RAM}"
echo "Firmware: $([ "${UEFI}" -eq 1 ] && echo "UEFI (OVMF)" || echo "BIOS (SeaBIOS)")"
echo "Accel:  ${ACCEL}"
[ "${ACCEL}" = "tcg" ] && echo "        (TCG is software emulation - expect it to be slow)"
echo ""

QEMU_ARGS=(-m "${RAM}" "${ACCEL_ARGS[@]}" -vga std)

if [ "${UEFI}" -eq 1 ]; then
    if ! OVMF_FW="$(find_ovmf)"; then
        echo "ERROR: OVMF firmware not found. Install it or point the script at it:" >&2
        echo "  Debian: sudo apt-get install ovmf" >&2
        echo "  Fedora: sudo dnf install edk2-ovmf" >&2
        echo "  macOS:  brew install qemu   (ships edk2 firmware)" >&2
        echo "  Or:     OVMF_CODE=/path/OVMF_CODE.fd OVMF_VARS=/path/OVMF_VARS.fd $0 --uefi ..." >&2
        exit 1
    fi
    OVMF_CODE_FD="${OVMF_FW%% *}"
    OVMF_VARS_FD="${OVMF_FW##* }"
    # OVMF needs a writable copy of the variable store; keep it between runs so
    # UEFI boot entries survive a reboot.
    if [ "${RESET_DISK}" -eq 1 ] || [ ! -f "${VARS_COPY}" ]; then
        cp "${OVMF_VARS_FD}" "${VARS_COPY}"
    fi
    QEMU_ARGS+=(
        -drive "if=pflash,format=raw,unit=0,readonly=on,file=${OVMF_CODE_FD}"
        -drive "if=pflash,format=raw,unit=1,file=${VARS_COPY}"
    )
fi

case "${MODE}" in
    live)
        echo "Live boot: the ISO boots to the live desktop."
        echo "To also test the installer, re-run with --install."
        echo ""
        QEMU_ARGS+=(-cdrom "${ISO}" -boot d)
        ;;
    install)
        if [ "${RESET_DISK}" -eq 1 ] && [ -f "${DISK}" ]; then
            echo "Removing existing test disk: ${DISK}"
            rm -f "${DISK}"
        fi
        if [ ! -f "${DISK}" ]; then
            echo "Creating blank test disk: ${DISK} (${DISK_SIZE})"
            qemu-img create -f qcow2 "${DISK}" "${DISK_SIZE}"
        else
            echo "Reusing existing test disk: ${DISK} (use --reset-disk to start over)"
        fi
        echo "Target disk inside the VM: /dev/vda"
        echo ""
        echo "Inside the VM: run 'Installa AuraOS', install to /dev/vda, reboot."
        echo "Then run: tools/qemu-smoke.sh --boot-installed${UEFI:+ --uefi}"
        echo ""
        QEMU_ARGS+=(-cdrom "${ISO}" -drive "file=${DISK},if=virtio,format=qcow2" -boot order=d)
        ;;
    installed)
        if [ ! -f "${DISK}" ]; then
            echo "ERROR: no test disk found at ${DISK}" >&2
            echo "Run 'tools/qemu-smoke.sh --install' first." >&2
            exit 1
        fi
        echo "Booting the INSTALLED system from: ${DISK}"
        echo "If it reaches the LXQt desktop, the installation is good."
        echo ""
        QEMU_ARGS+=(-drive "file=${DISK},if=virtio,format=qcow2" -boot c)
        ;;
esac

echo "Starting QEMU... (close the window to stop)"
exec qemu-system-x86_64 "${QEMU_ARGS[@]}"
