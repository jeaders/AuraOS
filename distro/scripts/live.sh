#!/bin/bash
# AuraOS live session bootstrap.
# live-boot and live-config perform the actual live setup; this script only
# makes sure the essential services are running in the live environment.

set -e

echo "Starting AuraOS Live..."

systemctl start NetworkManager || true
systemctl start lightdm || true

echo "AuraOS Live ready. Launch 'Installa AuraOS' from the desktop to install."
