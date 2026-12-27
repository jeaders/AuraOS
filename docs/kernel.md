# Kernel di AuraOS

AuraOS **non compila un kernel personalizzato**: usa il **kernel standard di Debian 13 "trixie"** (`linux-image-amd64`), aggiornato e sicuro, già incluso nella ISO dalla build.

Questo è un vantaggio importante per l'obiettivo del progetto: garantisce il massimo supporto hardware (vecchi PC, Mac, hardware moderno) senza doverlo mantenere a mano.

## Panoramica

Il kernel di Debian è già configurato per:
- Architettura x86_64
- Supporto hardware desktop completo
- Filesystem ext4, FAT/VFAT, squashfs
- Networking (WiFi, Ethernet)
- Input device (tastiera, mouse, touchpad)
- Grafica (DRM/KMS, framebuffer)
- Audio (ALSA)
- USB e ACPI (gestione energia)

## Configurazione del kernel

AuraOS usa la **config standard del kernel Debian**, che copre già tutto l'hardware target (early Apple, Broadcom WiFi, DRM/KMS per GPU vecchie, framebuffer). Sul sistema installato la trovi in `/boot/config-$(uname -r)`; quella della ISO è la stessa di Debian 13 "trixie". Non c'è una config custom da compilare né da mantenere.

## Aggiornare il kernel

Il kernel si aggiorna come qualsiasi pacchetto Debian, dopo l'installazione:

```bash
sudo apt update
sudo apt upgrade
```

## Firmware e driver

I firmware necessari all'hardware target sono installati dalla `base.list`:
- `firmware-linux` / `firmware-linux-nonfree` / `firmware-misc-nonfree`
- `firmware-brcm80211` (WiFi Broadcom, chip brcmfmac)
- `intel-microcode` / `amd64-microcode`

`firmware-b43-installer` è **volutamente non installato** in build: il suo postinst scarica il firmware Broadcom da internet, operazione fragile nel chroot della CI. Se il WiFi del MacBook (chip BCM43xx legacy) dovesse servirlo, va aggiunto offline come overlay.

## Note

- Il kernel viene installato automaticamente da `distro/build.sh` (`linux-image-amd64`)
- Su Mac e GPU vecchie, se la grafica non parte, avvia con **Safe Mode** (`nomodeset`) dal menu GRUB
