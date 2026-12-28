# Build di AuraOS

Questa guida spiega come buildare l'ISO di AuraOS da zero.

## Base

AuraOS è costruito con **debootstrap** a partire da **Debian 13 "trixie" (amd64)**, con desktop **LXQt** e installer **Calamares**. L'intera build è gestita da un unico script: [`distro/build.sh`](../distro/build.sh).

La build **richiede Linux** (usa `debootstrap`, `mksquashfs`, `xorriso`). Su macOS puoi preparare il progetto, ma la build finale va eseguita su Linux o tramite CI.

## Prerequisiti

### Debian / Ubuntu

```bash
sudo apt-get install -y \
    debootstrap \
    squashfs-tools \
    genisoimage \
    grub-common \
    fonts-dejavu-core \
    xorriso \
    syslinux-utils \
    qemu-system-x86 \
    qemu-utils \
    dosfstools \
    parted \
    mtools
```

- `grub-common` fornisce `grub-mkfont` (font grande del menu) e
  `/usr/share/grub/unicode.pf2`, `fonts-dejavu-core` il TrueType da cui nasce il
  font, `genisoimage` fornisce `isoinfo` usato dalla verifica in CI.

> I core GRUB (`BOOTX64.EFI`, `eltorito.img`, …) **non** vengono presi dal GRUB
> dell'host ma da quello **della rootfs** (Debian trixie, GRUB 2.12). L'host
> (es. il runner Ubuntu con GRUB 2.14) ha rimosso il driver video `efi_uga` che
> serve al MacBook late 2008: la build usa quindi il GRUB installato nella rootfs
> da `distro/packages/base.list` (`grub-pc-bin`, `grub-efi-amd64-bin`,
> `grub-efi-ia32-bin`), garantendo una ISO che avvia sia i Mac/PC con GOP sia
> quelli più vecchi con solo UGA. Vedi [`docs/grub.md`](grub.md).

Questi sono gli stessi pacchetti installati dalla CI (`.github/workflows/ci.yml`).

## Build

```bash
cd distro
sudo ./build.sh
```

Lo script, in sequenza:

1. Crea il root filesystem con `debootstrap --variant=minbase`
2. Copia la configurazione AuraOS (`distro/debian/`) nel rootfs
3. Installa i pacchetti elencati in `distro/packages/base.list` (LXQt, Calamares, firmware…)
4. Rigenera l'initramfs con supporto live (`live-boot`, `live-config`)
5. Crea il filesystem `squashfs` (compressione xz)
6. Genera l'**ISO ibrida BIOS + UEFI**: core GRUB con `grub-mkimage` (BIOS
   El Torito, UEFI x86_64 e i386), font del menu con `grub-mkfont`, **ESP FAT16**
   da 16 MiB creata a mano (compatibile con i Mac Intel più vecchi) e assemblaggio
   finale con `xorriso -as mkisofs` (MBR/GPT ibrido)

> La ISO non usa `grub-mkrescue`: quello costruisce la ESP in **FAT12**, che il
> firmware del MacBook late 2008 non sa leggere (schermo nero). Vedi
> [`docs/grub.md`](grub.md) per tutti i dettagli.

### Output

- `distro/AuraOS-1.0-amd64.iso` — immagine ISO avviabile
- `distro/AuraOS-1.0-amd64.iso.sha256` — checksum SHA256

## Test con QEMU

```bash
# Con KVM (Linux)
qemu-system-x86_64 -cdrom distro/AuraOS-1.0-amd64.iso -m 2G -enable-kvm

# Senza KVM (macOS)
qemu-system-x86_64 -cdrom distro/AuraOS-1.0-amd64.iso -m 2G
```

## Scrittura su USB

```bash
# Identifica il dispositivo USB (es. /dev/sdb)
lsblk

# Scrivi l'ISO
sudo dd if=distro/AuraOS-1.0-amd64.iso of=/dev/sdX bs=4M status=progress && sync
```

## Build CI

L'ISO viene buildata automaticamente su **GitHub Actions** ad ogni push sul branch `main`, e caricata come artifact.

## Troubleshooting

### debootstrap fallisce

Verifica la connessione internet e il mirror impostato in `distro/build.sh` (`MIRROR`).

### ISO non avviabile

Verifica che il kernel e l'initramfs siano presenti in `/live/` e che GRUB sia stato installato correttamente.

### Build interrotta

La build lavora in `/tmp/auraos-build`; rilanciala per ripartire da zero.
