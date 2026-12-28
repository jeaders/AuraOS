#!/bin/bash
# AuraOS post-installation configuration.
# Runs inside the freshly installed system (invoked by the installer).
# Kept intentionally minimal: Calamares does the heavy lifting.

set -e

export DEBIAN_FRONTEND=noninteractive

echo "=== AuraOS Post-Installation ==="

# Enable core services
systemctl enable NetworkManager || true
systemctl enable lightdm || true

# zram compressed swap (zram-tools): important on the 2 GB target machines.
systemctl enable zramswap || true

# Make sure LXQt is the default session
if [ -f /usr/share/xsessions/lxqt.desktop ]; then
    sed -i 's/^user-session=.*/user-session=lxqt/' /etc/lightdm/lightdm.conf || true
fi

echo "AuraOS post-installation complete."
