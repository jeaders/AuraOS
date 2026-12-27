#!/bin/bash
# AuraOS - write the live ISO to a USB stick (macOS / Linux)
#
# Usage:
#   tools/write-usb.sh <AuraOS-1.0-amd64.iso> <device>
#
#   macOS : device looks like /dev/diskN              (e.g. /dev/disk2)
#   Linux : device looks like /dev/sdX or /dev/nvme0n1 (e.g. /dev/sdb)
#
# The script NEVER guesses the device: you must pass it explicitly, and it
# asks for confirmation before writing. Writing erases the whole stick.

set -e

ISO="$1"
DEV="$2"

usage() { sed -n '2,12p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }

if [ -z "${ISO}" ] || [ -z "${DEV}" ]; then
    usage; exit 1
fi

if [ ! -f "${ISO}" ]; then
    echo "ERROR: ISO not found: ${ISO}" >&2
    exit 1
fi

if [ ! -e "${DEV}" ]; then
    echo "ERROR: device not found: ${DEV}" >&2
    exit 1
fi

echo "ISO:    ${ISO}"
echo "Device: ${DEV}"
echo ""
echo "WARNING: all data on ${DEV} will be ERASED."
printf "Type 'yes' to continue: "
read -r reply
[ "${reply}" = "yes" ] || { echo "Aborted."; exit 1; }

case "$(uname -s)" in
    Darwin)
        # Unmount the whole disk and all its partitions first.
        for part in "${DEV}" "${DEV}"*; do
            diskutil unmountDisk force "${part}" >/dev/null 2>&1 || true
        done
        echo "Writing (use Ctrl-T to see progress)..."
        # rdiskN is the raw device and is much faster than diskN.
        RAW="${DEV/\/dev\/disk/\/dev\/rdisk}"
        sudo dd if="${ISO}" of="${RAW}" bs=4m
        sync
        diskutil eject "${DEV}" >/dev/null 2>&1 || true
        ;;
    Linux)
        echo "Writing..."
        sudo dd if="${ISO}" of="${DEV}" bs=4M status=progress conv=fsync
        sync
        ;;
    *)
        echo "ERROR: unsupported OS. On Windows use Rufus or balenaEtcher." >&2
        exit 1
        ;;
esac

echo ""
echo "Done. Remove the USB, boot from it and choose 'AuraOS' in the GRUB menu."
