#!/bin/sh
# AuraOS: first-boot cleanup of the live-installer leftovers.
#
# Calamares copies the live rootfs to the disk almost verbatim, so the live
# "Installa AuraOS" launchers (application-menu entry + desktop icon) and the
# installer's sudoers rule end up on the installed system too. This runs once
# after the first boot of an installed system and removes them, then drops a
# backup launcher (Back In Time, the Apple Time Machine equivalent) in their
# place: AuraOS ships no re-install entry point, only the backup tool.
#
# It never runs on the live medium (guarded by the systemd unit AND this check)
# and never blocks the boot: any failure is swallowed and only logged.
set -e

if grep -qw 'boot=live' /proc/cmdline 2>/dev/null; then
    exit 0
fi

log=/var/log/auraos-postinstall.log
: > "${log}" 2>/dev/null || true

# 1. Remove every AuraOS installer launcher, whatever copy it is.
for f in \
    /usr/bin/auraos-installer \
    /usr/share/applications/auraos-installer.desktop \
    /etc/skel/Desktop/auraos-installer.desktop \
    /etc/xdg/autostart/calamares-desktop-icon.desktop \
    /etc/sudoers.d/auraos-installer; do
    rm -f "${f}" >>"${log}" 2>&1 || true
done

# 2. Remove the launcher from every existing user's Desktop and drop the
#    Time-Machine-style backup icon there instead.
for home in /root /home/*; do
    [ -d "${home}/Desktop" ] || continue
    rm -f "${home}/Desktop/auraos-installer.desktop" >>"${log}" 2>&1 || true
    if [ -f /usr/share/applications/backintime-qt.desktop ]; then
        cp -f /usr/share/applications/backintime-qt.desktop \
            "${home}/Desktop/Backup.desktop" >>"${log}" 2>&1 || true
        chmod 0755 "${home}/Desktop/Backup.desktop" >>"${log}" 2>&1 || true
        chown --reference="${home}/Desktop" \
            "${home}/Desktop/Backup.desktop" >>"${log}" 2>&1 || true
    fi
done

# 3. Same for the skeleton, so any user created later also gets the backup icon
#    and no installer icon.
if [ -d /etc/skel/Desktop ] && [ -f /usr/share/applications/backintime-qt.desktop ]; then
    cp -f /usr/share/applications/backintime-qt.desktop \
        /etc/skel/Desktop/Backup.desktop >>"${log}" 2>&1 || true
    chmod 0755 /etc/skel/Desktop/Backup.desktop >>"${log}" 2>&1 || true
fi

mkdir -p /var/lib/auraos
touch /var/lib/auraos/postinstall-done
exit 0
