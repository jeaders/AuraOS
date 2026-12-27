![AuraOS](docs/banner.png)

# AuraOS

![Status](https://img.shields.io/badge/status-active-success)
![License](https://img.shields.io/badge/license-MIT-blue)
![Platform](https://img.shields.io/badge/platform-x86__64-lightgrey)
![Base](https://img.shields.io/badge/base-Debian%2013%20trixie-A81D33)
![Desktop](https://img.shields.io/badge/desktop-LXQt-4F46E5)

**AuraOS** è una **distribuzione Linux leggera e moderna**, basata su **Debian 13 "trixie" (64-bit)** con desktop **LXQt**. È pensata per dare nuova vita a computer non più supportati dai sistemi operativi moderni: vecchi PC a 64-bit, macchine a bassa RAM e Mac con EFI Apple.

Si avvia come **live USB** con un desktop completo già pronto all'uso e si installa sul disco in pochi minuti con l'installer grafico **Calamares**.

## Obiettivi

- Funzionare su **hardware datato** a 64-bit (Intel Core 2 Duo e successivi)
- Girare con **2 GB di RAM** (4 GB consigliati)
- Installarsi su **qualsiasi macchina** x86_64, incluso **MacBook late 2008**
- Restare **semplice, veloce e completa** con le app di uso quotidiano

## Caratteristiche

### Sistema operativo
- **Debian 13 "trixie"** (stabile e sicura)
- **Kernel Linux 6.x** con supporto hardware legacy e moderno
- **GRUB 2** con ISO ibrida **BIOS + UEFI** e voci *Normale / Safe Mode / Text Mode*
- **LXQt** come ambiente desktop (leggero e veloce)
- **systemd** + **LightDM** con autologin

### Installazione
- **Calamares**, l'installer grafico standard usato da molte distribuzioni
- Partizionamento automatico o manuale
- Voce e icona **"Installa AuraOS"** disponibili sia nel menu sia sul desktop live

### Identità visiva (branding)
- **Logo e sfondo** AuraOS (blu/viola) su desktop, login e installer
- **GRUB, LightDM, Calamares e Plymouth** personalizzati con il brand AuraOS
- **`/etc/os-release`** identifica il sistema come *AuraOS 1.0*

### Compatibilità hardware
- **GPU Intel / AMD / NVIDIA**: driver open source (mesa, intel, radeon, nouveau) + fallback VESA/fbdev
- **WiFi Broadcom / Apple**: firmware `brcm80211` e `b43`
- **Batteria e ventole**: `tlp` e `thermald`
- **RAM**: da 2 GB in su

### Software preinstallato
- **Desktop:** LXQt (QTerminal, PCManFM-Qt, FeatherPad, Screengrab, qps)
- **Internet:** Firefox ESR, NetworkManager
- **Office:** LibreOffice (Writer, Calc, Impress), qpdfview
- **Grafica:** GIMP, Inkscape, ImageMagick
- **Video/Audio:** VLC, MPV, Audacity, FFmpeg
- **Sviluppo:** Git, Vim, Nano, Python 3 + pip, GCC/G++
- **Utilità:** GParted, Synaptic, Hardinfo, lshw, ncdu, rclone

## Requisiti

| | Minimi | Consigliati |
|---|---|---|
| CPU | x86_64 (64-bit obbligatorio) | Intel Core 2 Duo o superiore |
| RAM | 2 GB | 4 GB o più |
| Disco | 16 GB | SSD 32 GB+ |
| Firmware | BIOS o UEFI | UEFI |

> **Nota:** Debian 13 non supporta più l'installazione su CPU a 32-bit (i386). Serve una CPU **a 64-bit**.

## Installazione

### 1. Ottieni la ISO

- **Release stabile:** scarica `AuraOS-1.0-amd64.iso` (+ `.sha256`) da [Releases](https://github.com/jeaders/AuraOS/releases).
- **Build più recente (CI):** GitHub → **Actions** → workflow *AuraOS Real Distro CI* → ultima run verde di `real-distro` → scarica l'artifact **`AuraOS-1.0-amd64`**.

### 2. Scrivi la USB

```bash
# macOS: trova il disco con `diskutil list` (es. /dev/disk2)
# Linux: trova il disco con `lsblk` (es. /dev/sdb)
sudo tools/write-usb.sh AuraOS-1.0-amd64.iso /dev/sdX
```

### 3. Avvia e installa

1. Avvia dal supporto:
   - **Mac**: tieni premuto `Option` (⌥) all'avvio e seleziona la USB
   - **PC**: entra nel BIOS/UEFI (F2, F12, Canc) e avvia da USB
2. Nel menu GRUB scegli **AuraOS** (o **Safe Mode** se la grafica non parte)
3. Sulla scrivania live avvia **"Installa AuraOS"** (Calamares) e segui la procedura
4. Riavvia e rimuovi la USB

> Guida dettagliata (partizionamento, dual boot, troubleshooting): [`docs/installation.md`](docs/installation.md).

### Test in VM

```bash
qemu-system-x86_64 -cdrom distro/AuraOS-1.0-amd64.iso -m 2G -enable-kvm
```

## Build da sorgente

### Prerequisiti

```bash
sudo apt-get install -y \
    debootstrap squashfs-tools genisoimage \
    grub-pc-bin grub-efi-amd64-bin xorriso syslinux-utils \
    qemu-system-x86 qemu-utils dosfstools parted mtools
```

### Build

```bash
cd distro
sudo ./build.sh
```

Output: `distro/AuraOS-1.0-amd64.iso`

La build viene eseguita automaticamente via **GitHub Actions** ad ogni push sul branch `real-distro`.

## Struttura del progetto

```
AuraOS/
├── distro/                   # Sistema di build della distro (prodotto principale)
│   ├── build.sh              # Script di build principale (rootfs → squashfs → ISO)
│   ├── branding/             # Asset e configurazione del brand AuraOS
│   │   ├── logo.svg / .png    # Logo (vettoriale + PNG)
│   │   ├── wallpaper.png      # Sfondo desktop / login
│   │   ├── grub-background.png
│   │   ├── calamares/         # Immagini branding dell'installer
│   │   ├── plymouth/          # Logo per la splash di avvio
│   │   └── overlay/           # File applicati al rootfs (os-release, LightDM,
│   │                          #   Calamares, Plymouth, sfondo desktop)
│   ├── boot/grub/            # Configurazione GRUB della ISO
│   ├── debian/               # File da copiare nel rootfs
│   │   ├── etc/              # lightdm, apt, skel, sudoers
│   │   ├── boot/             # GRUB del sistema installato
│   │   └── usr/              # Launcher Calamares
│   ├── packages/base.list    # Elenco pacchetti (LXQt, Calamares, firmware)
│   └── scripts/              # live.sh, post-install.sh
├── desktop/                  # Desktop web AuraOS (prodotto separato, NON nell'ISO)
│   ├── index.html
│   ├── css/style.css
│   ├── js/app.js
│   └── js/ai/tutor.js
├── docs/                     # Documentazione
├── main.js / preload.js      # Wrapper Electron per il desktop web
├── Makefile                  # Automazione build
└── README.md
```

## Il desktop web (prodotto separato)

La cartella [`desktop/`](desktop) contiene **AuraOS Web Desktop**: un sistema operativo virtuale in HTML/CSS/JavaScript puro (window manager, app, tutor AI) che gira **dentro il browser**.

**Non fa parte della distro Linux leggera** (un browser completo richiederebbe 400–800 MB di RAM, incompatibile con i PC target). È mantenuto come prodotto a sé stante e può essere usato come:

- **PWA**: pubblicato e "installato" dal browser
- **App desktop Electron**: `npm install && npm start`
- **Demo / vetrina** del progetto

## Documentazione

Vedi la cartella [`docs/`](docs).

## Contributi

Vedi [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Licenza

MIT License — vedi [`LICENSE`](LICENSE).

## Copyright

Copyright Alex Mirici
Sito: https://alexmirici.netlify.app
