#!/bin/sh
# AuraOS: install any hardware firmware that is still missing (best effort).
#
# The live image already ships a broad firmware set (Wi-Fi, Ethernet, GPU), so
# on the target machines this normally does nothing. When a device needs
# firmware that Debian keeps outside the installer (for example some older
# Broadcom b43 chips), this fetches it once the machine is online.
#
# It is started at most once per installation (see auraos-firmware.service) and
# never blocks boot: any failure is swallowed and only logged.
set -e

# Only run on an installed system, never on the live medium. The systemd unit
# already guards on this, but keep the check so the script is safe to run by
# hand too.
if grep -qw 'boot=live' /proc/cmdline 2>/dev/null; then
    exit 0
fi

command -v isenkram-autoinstall-firmware >/dev/null 2>&1 || exit 0

mkdir -p /var/lib/auraos
log=/var/log/auraos-firmware.log

# isenkram inspects the PCI/USB ids and installs the matching firmware
# packages from the configured repositories. -y makes it non-interactive.
isenkram-autoinstall-firmware -y >>"${log}" 2>&1 || true

# Mark as done so the unit does not run again on every boot.
touch /var/lib/auraos/firmware-done
exit 0
