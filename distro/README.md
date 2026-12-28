# AuraOS Real Distro

**AuraOS** è una distribuzione Linux reale, leggera e moderna, basata su **Debian 13 "trixie"**. È progettata per:

- **Vecchi PC a 64-bit** non più adatti ai sistemi operativi moderni
- **Computer con problemi** con OS recenti (es. Windows 10/11)
- **Sistemi a bassa RAM** (2 GB in su)
- **MacBook late 2008** e MAC 64-bit con EFI Apple
- **Hardware x86_64** generico Intel/AMD

> Nota importanti sull'hardware:
> - Serve una CPU **a 64-bit** (Core 2 Duo, Athlon 64 o successivi). Debian 13 non supporta più l'installazione su CPU a 32-bit.
> - Su **Mac** conviene usare la voce **"AuraOS (Safe Mode - nomodeset)"** se la grafica non parte correttamente.
> - Su **2 GB di RAM** conviene usare Firefox e tenere poche schede aperte: il browser è il programma più pesante.

## Caratteristiche

### Sistema Operativo Reale
- **Debian 13 "trixie"** base (stabile e sicura)
- **Kernel Linux 6.x** con supporto per hardware legacy e moderno
- **GRUB 2** con ISO ibrida BIOS+UEFI e voci Normale / Safe Mode / Text Mode
- **LXQt** desktop environment (leggero e veloce)
- **systemd** init system
- **LightDM** display manager con autologin

### Installazione
- Con **Calamares**, l'installer grafico standard usato da molte distribuzioni
- Partizionamento automatico o manuale
- **EFI**: la partizione di sistema EFI è montata su `/boot/efi` (minimo 32 MiB), così la partizione EFI Apple (~200 MB) dei Mac viene **riusata** invece di essere rifiutata
- **Swap**: swap su disco "small" pre-selezionata per i sistemi a bassa RAM (integrata dalla swap compressa **zram** in memoria)
- Voce/icona **"Installa AuraOS"** disponibile sia nel menu che sul desktop live

### Compatibilità Hardware
- **GPU Intel / AMD / NVIDIA**: driver open source (mesa, intel, radeon, nouveau) + fallback VESA/fbdev
- **WiFi Broadcom / Apple**: firmware `brcm80211` e `b43`
- **Batteria / ventole**: `tlp` e `thermald`
- **RAM**: funziona da 2 GB; 4 GB consigliati

### Software preinstallato

**Desktop:** LXQt (QTerminal, PCManFM-Qt, FeatherPad, Screengrab, qps)

**Internet:** Firefox ESR, Network Manager

**Office:** LibreOffice (Writer, Calc), qpdfview, LXImage-Qt

**Grafica:** ImageMagick

**Video/Audio:** VLC, MPV, Audacity, FFmpeg

**Sviluppo:** Git, Vim, Nano, Python 3 + pip, GCC/G++

**Utilità:** GParted, Synaptic, Hardinfo, lshw, ncdu, rclone

**Memoria:** swap compressa **zram** (`zram-tools`, attiva di default)

> **Nota:** per tenere l'ISO leggera e il sistema reattivo su 2 GB di RAM, **Impress**, **GIMP** e **Inkscape** non sono preinstallati: si installano a richiesta con Synaptic o `sudo apt install`.

### Driver e firmware
- `firmware-linux` / `firmware-linux-nonfree` / `firmware-misc-nonfree`
- `firmware-brcm80211` (WiFi Broadcom/Apple; `firmware-b43-installer` si installa a richiesta)
- `intel-microcode` / `amd64-microcode`
- `mesa-va-drivers` / `mesa-vdpau-drivers` / `va-driver-all`
- Driver X.Org per Intel, AMD, NVIDIA (nouveau), VESA, fbdev
- `tlp` / `tlp-rdw` / `thermald` per laptop e vecchi PC

## Branding

Tutti gli asset del brand sono in `distro/branding/` e vengono applicati dalla build:

- **Logo** `logo.svg` (vettoriale) + `logo.png` — login, installer e impostazioni
- **Sfondo** `wallpaper.png` — desktop (LXQt/PCManFM-Qt) e login (LightDM)
- **GRUB** `grub-background.png` + `grub/theme.txt` — menu di avvio della ISO
- **Calamares** `calamares/` — logo, benvenuto e slide dell'installer
- **Plymouth** `plymouth/` — splash di avvio
- **`overlay/`** — file applicati al rootfs **dopo** l'installazione dei pacchetti, così
  il brand AuraOS prevale sui valori predefiniti di Debian: `os-release`, greeter
  LightDM, branding Calamares (`/etc/calamares/branding/debian/`), tema Plymouth e
  sfondo desktop di default (`/etc/skel`).

Stile: gradiente **blu → viola** (#2563EB → #7C3AED) con marchio "A" arrotondato.

## Requisiti

### Minimi
- CPU: x86_64 (Intel/AMD) — 64-bit obbligatorio
- RAM: 2 GB
- Disco: 16 GB
- BIOS o UEFI

### Consigliati
- CPU: Intel Core 2 Duo o superiore
- RAM: 4 GB o più
- Disco: SSD 32 GB+
- GPU: Intel HD, AMD Radeon, NVIDIA (driver open source)

## Download e verifica

```bash
wget https://github.com/jeaders/AuraOS/releases/download/v1.0/AuraOS-1.0-amd64.iso
sha256sum -c AuraOS-1.0-amd64.iso.sha256
```

## Installazione

### Da USB

1. Crea la USB avviabile:
   ```bash
   sudo dd if=AuraOS-1.0-amd64.iso of=/dev/sdX bs=4M status=progress && sync
   ```
2. Avvia dal supporto:
   - **Mac**: tieni premuto `Option` (⌥) all'avvio e seleziona la USB
   - **PC**: entra nel BIOS/UEFI (F2, F12, Canc) e seleziona l'avvio da USB
3. Nel menu GRUB scegli **AuraOS** (o **Safe Mode** se la grafica non parte)
4. Sulla scrivania live avvia **"Installa AuraOS"** (Calamares) e segui la procedura
5. Riavvia e rimuovi la USB

## Build da Sorgente

### Prerequisiti

```bash
sudo apt-get install -y \
    debootstrap \
    squashfs-tools \
    genisoimage \
    grub-common \
    grub-pc-bin \
    grub-efi-amd64-bin \
    grub-efi-ia32-bin \
    fonts-dejavu-core \
    xorriso \
    syslinux-utils \
    qemu-system-x86 \
    qemu-utils \
    dosfstools \
    parted \
    mtools
```

- `grub-common` → `grub-mkfont` (font grande del menu GRUB)
- `grub-efi-ia32-bin` → core `i386-efi` (`BOOTIA32.EFI`, best-effort)
- `fonts-dejavu-core` → TrueType da cui nasce il font del menu
- `genisoimage` → `isoinfo`, usato dalla verifica ISO in CI

### Build

```bash
cd distro
sudo ./build.sh
```

Output: `AuraOS-1.0-amd64.iso`

### Test

```bash
qemu-system-x86_64 -cdrom AuraOS-1.0-amd64.iso -m 2G -enable-kvm
```

Su macOS (senza KVM):
```bash
qemu-system-x86_64 -cdrom AuraOS-1.0-amd64.iso -m 2G
```

## Configurazione post-installazione

### Rete
```bash
nmcli dev wifi list
nmcli dev wifi connect "SSID" password "password"
```

### Audio
```bash
alsamixer
speaker-test -c 2
```

### Grafica e video
```bash
# Se hai problemi di schermata nera, avvia con "Safe Mode" (nomodeset)
sudo nano /etc/default/grub
sudo update-grub
```

### Luminosità e batteria
```bash
xbacklight -set 50
brightnessctl s 50%
tlp-stat -b
```

### Aggiornamenti
```bash
sudo apt update && sudo apt upgrade
```

## Troubleshooting

**WiFi non funziona:**
```bash
sudo apt install firmware-b43-installer
sudo modprobe b43
```

**Schermata nera:**
- Avvia con la voce **"AuraOS (Safe Mode - nomodeset)"** dal menu GRUB

**Audio non funziona:**
```bash
sudo alsa force-reload
```

**Trackpad non funziona:**
```bash
sudo apt install xserver-xorg-input-libinput
```

## Struttura del progetto

```
AuraOS/
├── distro/                      # Sistema di build della distro
│   ├── build.sh                # Script di build principale
│   ├── branding/               # Asset e configurazione del brand AuraOS
│   │   ├── logo.svg / .png      # Logo (vettoriale + PNG)
│   │   ├── wallpaper.png        # Sfondo desktop / login
│   │   ├── calamares/           # Immagini branding dell'installer
│   │   ├── plymouth/            # Logo per la splash di avvio
│   │   └── overlay/             # File applicati al rootfs dopo l'install dei pacchetti
│   ├── boot/
│   │   └── grub/               # Configurazione GRUB della ISO
│   ├── debian/
│   │   ├── etc/                # Configurazione di sistema (lightdm, apt, skel, sudoers, zram)
│   │   ├── boot/               # Configurazione GRUB del sistema installato
│   │   └── usr/                # File AuraOS (launcher installer)
│   ├── packages/
│   │   └── base.list           # Elenco pacchetti
│   └── scripts/
│       ├── live.sh             # Bootstrap sessione live
│       └── post-install.sh     # Configurazione post-installazione
├── desktop/                     # Desktop web AuraOS (prodotto separato, NON incluso nell'ISO)
├── docs/                        # Documentazione
└── README.md
```

## Build CI

L'ISO di AuraOS viene buildata automaticamente su GitHub Actions ad ogni push su `main`.

[![Build ISO](https://github.com/jeaders/AuraOS/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/jeaders/AuraOS/actions/workflows/ci.yml)

Gli artifact sono disponibili nella sezione Actions del repository.

## Supporto

- **GitHub**: https://github.com/jeaders/AuraOS
- **Issues**: https://github.com/jeaders/AuraOS/issues
- **Discussions**: https://github.com/jeaders/AuraOS/discussions

## Licenza

MIT License - vedi file LICENSE

## Credits

AuraOS è basato su Debian e utilizza software open source.
Ispirato da: Debian, LXQt, GRUB, Calamares e la comunità open source.
