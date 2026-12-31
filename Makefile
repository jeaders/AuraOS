.PHONY: help build packages apt-repo gpg-key test test-no-kvm test-install test-boot-installed test-uefi test-install-uefi test-boot-installed-uefi validate validate-all release clean

VERSION   = $(shell cat distro/VERSION)-amd64
ISO       = distro/AuraOS-$(VERSION).iso

help:
	@echo "AuraOS Build System"
	@echo ""
	@echo "Targets:"
	@echo "  build             - Build the AuraOS ISO (requires root)"
	@echo "  packages          - Build the auraos-* .deb packages only"
	@echo "  apt-repo          - Build (and sign, if AURAOS_GPG_KEY is set) the APT repository"
	@echo "  gpg-key           - Create/export the AuraOS signing key (tools/auraos-gpg-setup.sh)"
	@echo "  test              - Boot the live ISO in QEMU (auto accel)"
	@echo "  test-no-kvm       - Boot the live ISO in QEMU (software emulation)"
	@echo "  test-install      - Boot the ISO + a blank disk to test the installer"
	@echo "  test-boot-installed - Boot the installed test disk"
	@echo "  test-uefi         - Boot the live ISO in QEMU (UEFI/OVMF)"
	@echo "  test-install-uefi - Test the installer in UEFI mode"
	@echo "  test-boot-installed-uefi - Boot the installed disk in UEFI mode"
	@echo "  validate          - Validate the distro build files"
	@echo "  validate-all      - Run all validations"
	@echo "  release           - Tag a release (TAG=v1.1) and push it; CI then publishes the ISO"
	@echo "  clean             - Remove build artifacts"
	@echo ""
	@echo "Examples:"
	@echo "  make build            # Build distro/AuraOS-$(VERSION).iso"
	@echo "  make test             # Boot it in QEMU"

build:
	cd distro && sudo ./build.sh

# The auraos-* packages are also built automatically by build.sh (step 0); this
# target is for building/iterating on them alone.
packages:
	bash distro/packaging/build-packages.sh

# Assemble the APT repository from the built packages. Set AURAOS_GPG_KEY (and
# GNUPGHOME, if you keep the key outside ~/.gnupg) to sign it.
apt-repo: packages
	bash tools/build-apt-repo.sh distro/build/debs distro/build/apt-repo

gpg-key:
	bash tools/auraos-gpg-setup.sh

test:
	tools/qemu-smoke.sh $(ISO)

test-no-kvm:
	QEMU_ACCEL=tcg tools/qemu-smoke.sh $(ISO)

test-install:
	tools/qemu-smoke.sh --install

test-boot-installed:
	tools/qemu-smoke.sh --boot-installed

test-uefi:
	tools/qemu-smoke.sh --uefi

test-install-uefi:
	tools/qemu-smoke.sh --install --uefi

test-boot-installed-uefi:
	tools/qemu-smoke.sh --boot-installed --uefi

validate:
	@echo "Validating distro files..."
	@bash -n distro/build.sh && echo "distro/build.sh OK"
	@bash -n distro/packaging/build-packages.sh && echo "build-packages.sh OK"
	@bash -n distro/scripts/live.sh && echo "distro/scripts/live.sh OK"
	@bash -n distro/scripts/post-install.sh && echo "distro/scripts/post-install.sh OK"
	@bash -n tools/qemu-smoke.sh && echo "tools/qemu-smoke.sh OK"
	@bash -n tools/write-usb.sh && echo "tools/write-usb.sh OK"
	@bash -n tools/auraos-gpg-setup.sh && echo "tools/auraos-gpg-setup.sh OK"
	@bash -n tools/build-apt-repo.sh && echo "tools/build-apt-repo.sh OK"
	@sh -n distro/debian/usr/bin/auraos-installer && echo "installer wrapper OK"
	@sh -n distro/packaging/auraos-updater/root/usr/libexec/auraos-updater-helper && echo "updater helper OK"
	@python3 -c "import ast; ast.parse(open('distro/packaging/auraos-updater/root/usr/bin/auraos-updater').read())" && echo "updater GUI OK"
	@test -f distro/VERSION && echo "VERSION OK"
	@test -f distro/debian/etc/apt/sources.list && echo "sources.list OK"
	@test -f distro/debian/etc/lightdm/lightdm.conf && echo "lightdm.conf OK"
	@test -f distro/packages/base.list && echo "base.list OK"
	@test -f distro/boot/grub/grub.cfg && echo "grub.cfg OK"
	@grep -q '^calamares$$' distro/packages/base.list && echo "calamares OK"
	@test -f distro/branding/logo.png && echo "branding logo OK"
	@test -f distro/branding/wallpaper.png && echo "branding wallpaper OK"
	@test -f distro/branding/lock.png && echo "lock screen image OK"
	@test -f distro/branding/overlay/usr/lib/os-release && echo "os-release OK"
	@test -f distro/branding/overlay/etc/calamares/branding/debian/branding.desc && echo "calamares branding OK"
	@test -f distro/branding/overlay/etc/calamares/modules/partition.conf && echo "calamares partition.conf OK"
	@test -f distro/branding/overlay/etc/calamares/modules/packages.conf && echo "calamares packages.conf OK"
	@test -f distro/debian/etc/default/zramswap && echo "zramswap config OK"
	@grep -q '^zram-tools$$' distro/packages/base.list && echo "zram-tools OK"
	@test ! -e distro/branding/grub/theme.txt && echo "no graphical grub theme OK"
	@test ! -e distro/branding/grub-background.png && echo "no grub theme background OK"
	@! grep -q 'set theme=' distro/boot/grub/grub.cfg && echo "live grub menu plain text OK"
	@! grep -q 'set theme=' distro/debian/boot/grub/grub.cfg && echo "installed grub menu plain text OK"
	@test -f distro/branding/overlay/etc/xdg/lxqt/lxqt.conf && echo "lxqt config OK"
	# --- auraos-* packages (the updatable half) ---
	@test -f distro/packaging/auraos-branding/root/usr/share/lxqt/themes/auraos/lxqt-panel.qss && echo "auraos desktop theme OK"
	@test -f distro/packaging/auraos-branding/root/usr/share/qtermwidget6/color-schemes/AuraOS.colorscheme && echo "qterminal scheme OK"
	@test -f distro/packaging/auraos-desktop/root/etc/X11/Xsession.d/50-auraos-hidpi && echo "display scaling hook OK"
	@test -x distro/branding/overlay/usr/bin/lxqt-about && echo "About footer redirect OK"
	@test -f distro/branding/overlay/usr/share/icons/hicolor/scalable/apps/lxqt-about.svg && echo "About footer icon OK"
	@bash -n distro/packaging/auraos-system/root/usr/local/bin/auraos-firmware-setup.sh && echo "firmware setup OK"
	@bash -n distro/packaging/auraos-system/root/usr/local/bin/auraos-postinstall.sh && echo "postinstall script OK"
	@test -f distro/packaging/auraos-system/root/usr/lib/systemd/system/auraos-firmware.service && echo "firmware service OK"
	@test -f distro/packaging/auraos-system/root/usr/lib/systemd/system/auraos-postinstall.service && echo "postinstall service OK"
	@test -f distro/packaging/auraos-system/root/etc/apt/apt.conf.d/99auraos-auto-upgrades && echo "auto security upgrades OK"
	@grep -q 'security' distro/packaging/auraos-system/root/etc/apt/apt.conf.d/99auraos-auto-upgrades && echo "auto upgrades security-only OK"
	# --- AuraOS config overlay (ISO-only branding -> updatable via apt) ---
	@sh -n distro/packaging/auraos-system/root/usr/libexec/auraos-config-apply && echo "config overlay apply script OK"
	@test ! -e distro/packaging/auraos-system/root/etc/grub.d/40_auraos_theme && echo "no grub theme on installed system OK"
	@sh -n distro/packaging/auraos-system/postinst && echo "auraos-system postinst OK"
	@grep -q 'branding/overlay' distro/packaging/build-packages.sh && echo "config overlay staged OK"
	@grep -q 'themes/auraos' distro/packaging/auraos-system/root/usr/libexec/auraos-config-apply && echo "grub theme cleanup OK"
	@grep -q 'SYSTEM_VERSION' distro/packaging/build-packages.sh && echo "per-component versioning OK"
	@test -f distro/packaging/auraos-archive-keyring/root/etc/apt/sources.list.d/auraos.list && echo "apt source baked OK"
	@sh -n distro/packaging/auraos-archive-keyring/postinst && echo "keyring postinst OK"
	@grep -q 'DEBIAN/postinst' distro/packaging/build-packages.sh && echo "keyring postinst shipped OK"
	@test -f site/index.html && echo "landing page OK"
	@test -f distro/packaging/auraos-updater/root/usr/bin/auraos-updater && echo "updater GUI file OK"
	@test -f distro/packaging/auraos-updater/root/usr/share/applications/auraos-updater.desktop && echo "updater menu entry OK"
	@test -f distro/packaging/auraos-updater/root/usr/share/polkit-1/actions/org.auraos.updater.policy && echo "updater polkit action OK"
	@grep -q 'new_pkg "auraos-updater"' distro/packaging/build-packages.sh && echo "updater packaged OK"
	# --- package / repo tooling ---
	@grep -q 'signed-by=/usr/share/keyrings/auraos-archive-keyring.gpg' distro/packaging/auraos-archive-keyring/root/etc/apt/sources.list.d/auraos.list && echo "repo signed-by pin OK"
	@grep -q 'AURAOS_GPG_KEY' tools/build-apt-repo.sh && echo "repo signing hook OK"
	@grep -q 'build-packages.sh' distro/build.sh && echo "packages built from build.sh OK"
	@grep -q 'auraos-debs' distro/build.sh && echo "packages installed into ISO OK"
	@grep -q 'detach-sign' distro/build.sh && echo "ISO signing hook OK"
	# --- desktop contents ---
	@grep -q '^isenkram-cli$$' distro/packages/base.list && echo "isenkram-cli OK"
	@grep -q '^firmware-iwlwifi$$' distro/packages/base.list && echo "wifi firmware OK"
	@grep -q '^libmpv2$$' distro/packages/base.list && echo "hypnotix deps OK"
	@grep -q 'HYPNOTIX_DEB_SHA256' distro/build.sh && echo "hypnotix pin OK"
	@test -f docs/banner.png && echo "banner OK"
	@grep -q '^dkms$$' distro/packages/base.list && echo "dkms OK"
	@grep -q '^broadcom-sta-dkms$$' distro/packages/base.list && echo "broadcom wifi OK"
	@grep -q '^vokoscreen-ng$$' distro/packages/base.list && echo "screen recorder OK"
	@grep -q '^light-locker$$' distro/packages/base.list && echo "screen locker OK"
	@grep -q 'light-locker-command' distro/branding/overlay/etc/xdg/lxqt/session.conf && echo "LXQt lock command OK"
	@grep -q '^backintime-qt$$' distro/packages/base.list && echo "backup app OK"
	@grep -q '^timeshift$$' distro/packages/base.list && echo "timeshift OK"
	@grep -q '^flatpak$$' distro/packages/base.list && echo "flatpak OK"
	@test -f distro/packaging/auraos-system/root/etc/flatpak/remotes.d/flathub.flatpakrepo && echo "flathub remote OK"
	@grep -q 'Url=https://dl.flathub.org/repo/' distro/packaging/auraos-system/root/etc/flatpak/remotes.d/flathub.flatpakrepo && echo "flathub url OK"
	@grep -q '^      - calamares$$' distro/branding/overlay/etc/calamares/modules/packages.conf && echo "installer removal OK"
	@grep -q 'auraos-postinstall.service' distro/build.sh && echo "postinstall service enabled OK"
	@grep -q 'display-im\*.desktop' distro/build.sh && echo "imagemagick label fix OK"
	@echo "All validations passed."

validate-all: validate

release:
	@test -n "$(TAG)" || { echo "Usage: make release TAG=v1.1"; exit 1; }
	git tag -a "$(TAG)" -m "AuraOS $(TAG)"
	git push origin "$(TAG)"
	@echo "Tag $(TAG) pushed. CI will build the ISO and publish the GitHub Release."

clean:
	rm -f distro/*.iso distro/*.iso.sha256 distro/*.iso.asc
	rm -rf distro/build dist
	rm -rf distro/packaging/*/DEBIAN
	find . -name "*.log" -delete

.DEFAULT_GOAL := help
