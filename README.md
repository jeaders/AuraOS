![AuraOS](docs/banner.png)

# AuraOS

![Status](https://img.shields.io/badge/status-active-success)
![Version](https://img.shields.io/badge/version-1.2-8031FC)
![License](https://img.shields.io/badge/license-MIT-blue)
![Platform](https://img.shields.io/badge/platform-x86__64-lightgrey)
![Base](https://img.shields.io/badge/base-Debian%2013%20trixie-A81D33)
![Desktop](https://img.shields.io/badge/desktop-LXQt-4F46E5)

**AuraOS** è una distribuzione Linux **basata su Debian 13 "trixie" (amd64)** con desktop **LXQt**. Nasce per ridare vita a computer non più supportati dai sistemi operativi moderni: PC a 64-bit, macchine con poca RAM e Mac con EFI Apple.

Si avvia come **live USB** con un desktop completo già pronto all'uso e si installa sul disco in pochi minuti con l'installer grafico **Calamares**. Dopo l'installazione, i componenti AuraOS e le patch di sicurezza Debian arrivano tramite un **repository APT proprietario firmato GPG** e un'app grafica di aggiornamento: non serve mai riscrivere l'ISO per tenere il sistema aggiornato.

> **Sito:** <https://jeaders.github.io/AuraOS/> &nbsp;·&nbsp; **Repository pacchetti:** <https://jeaders.github.io/AuraOS/apt/>

## Indice

- [Panoramica](#panoramica)
- [Caratteristiche](#caratteristiche)
- [Requisiti](#requisiti)
- [Download e verifica](#download-e-verifica)
- [Creare la USB di avvio](#creare-la-usb-di-avvio)
- [Installazione](#installazione)
- [Aggiornamenti](#aggiornamenti)
- [Build da sorgente](#build-da-sorgente)
- [Struttura del progetto](#struttura-del-progetto)
- [Documentazione](#documentazione)
- [Contribuire](#contribuire)
- [Licenza](#licenza)
- [Autore](#autore)

## Panoramica

| | |
|---|---|
| **Base** | Debian 13 "trixie" (amd64, 64-bit) |
| **Desktop** | LXQt (Qt6) con window manager xfwm4 |
| **Avvio** | ISO ibrida **BIOS + UEFI**, live con autologin |
| **Installer** | Calamares (grafico) |
| **Aggiornamenti** | APT + repository AuraOS firmato GPG + app grafica |
| **Licenza** | MIT |

AuraOS conserva il meglio dell'ecosistema Debian — stabilità, sicurezza, universalità — e aggiunge un'identità visiva curata, un set di applicazioni pronto all'uso e strumenti di manutenzione pensati per l'utente finale.

## Caratteristiche

### Sistema operativo

- **Debian 13 "trixie"** (stabile, sicura, aggiornata)
- **Kernel Linux 6.x** con supporto hardware legacy e moderno
- **GRUB 2** con ISO ibrida **BIOS + UEFI** e voci *Normale / Safe Mode / Text Mode*
- **LXQt** — ambiente desktop leggero e reattivo
- **systemd** come init e **LightDM** con autologin nella sessione live
- **Swap compressa zram** (`zram-tools`) attiva di default: aiuta molto sui sistemi con 2 GB di RAM

### Installazione

- **Calamares**, l'installer grafico standard, con partizionamento automatico o manuale
- **Partizione EFI riusata senza formattazione** (montata su `/boot/efi`): sui Mac la partizione EFI Apple (~200 MB) e il resto del disco vengono preservati per il dual boot con macOS
- Voce e icona **"Installa AuraOS"** sia nel menu applicazioni sia sul desktop live
- Dopo l'installazione l'icona dell'installer viene rimossa e sostituita da uno strumento di **backup**

### Identità visiva (branding)

- **Logo, sfondo e temi** AuraOS (gradiente blu → viola `#246DFD` → `#8031FC`) su desktop, login e installer
- **GRUB, LightDM, Calamares e Plymouth** personalizzati con il brand AuraOS
- Tema **LXQt**, schema colori di **QTerminal** e decorazioni finestre (**xfwm4**) dedicati
- **`/etc/os-release`** identifica il sistema come *AuraOS 1.2*

### Aggiornamenti e repository

- **Repository APT AuraOS firmato GPG** — `https://jeaders.github.io/AuraOS/apt/`
- **Sito del progetto** (landing page statica) — `https://jeaders.github.io/AuraOS/`
- I componenti **`auraos-*`** (branding, desktop, servizi di sistema, updater) si aggiornano con `apt upgrade`, senza reinstallare la ISO
- **Patch di sicurezza automatiche** di Debian via `unattended-upgrades` (solo sicurezza, nessun riavvio automatico)
- App grafica **"Aggiornamenti AuraOS"** (PyQt6) nel menu, con autenticazione `pkexec`
- **ISO firmata GPG** oltre al checksum **SHA-256**

### Backup e dati

- **Back In Time** — backup a snapshot in stile Apple *Time Machine*, con interfaccia Qt, già installato
- **Timeshift** per snapshot di sistema e ripristino
- L'icona sul desktop diventa lo strumento di **backup** dopo l'installazione

### Compatibilità hardware

- **GPU Intel / AMD / NVIDIA**: driver open source (mesa, intel, radeon, nouveau) e fallback VESA/fbdev
- **WiFi Broadcom / Apple**: firmware `brcm80211` e `b43` (incluso `broadcom-sta-dkms`)
- **Batteria e temperature**: `tlp` e `thermald`
- **RAM**: da 2 GB in su

### Software preinstallato

- **Desktop:** LXQt (QTerminal, PCManFM-Qt, FeatherPad, Screengrab, qps)
- **Internet:** Firefox ESR, NetworkManager
- **Office:** qpdfview (PDF), LXImage-Qt
- **Grafica:** ImageMagick
- **Video/Audio:** VLC, MPV, Audacity, FFmpeg, vokoscreen-ng
- **Sviluppo:** Git, Vim, Nano, Python 3 + pip, GCC/G++
- **App moderne:** **Flatpak** con **Flathub** già configurato (per applicazioni non presenti in Debian)
- **Utilità:** GParted, Synaptic, Hardinfo, lshw, ncdu, rclone

> **Nota:** per mantenere l'ISO leggera e il sistema reattivo su 2 GB di RAM, **LibreOffice**, **GIMP**, **Inkscape** e **Telegram** non sono preinstallati. LibreOffice/GIMP/Inkscape si installano a richiesta con Synaptic o `sudo apt install`; **Telegram** (non presente nei repo stabili di Debian 13) si installa dal Flathub già configurato con `flatpak install -y flathub org.telegram.desktop`.

## Requisiti

| | Minimi | Consigliati |
|---|---|---|
| CPU | x86_64 (64-bit obbligatorio) | Intel Core 2 Duo o superiore |
| RAM | 2 GB | 4 GB o più |
| Disco | 16 GB | SSD 32 GB+ |
| Firmware | BIOS o UEFI | UEFI |

> **Nota:** Debian 13 non supporta più l'i386. Serve una CPU **a 64-bit**.

## Download e verifica

### Release stabile

Scarica dalla pagina [**Releases**](https://github.com/jeaders/AuraOS/releases):

- `AuraOS-1.2-amd64.iso` — immagine avviabile (BIOS + UEFI)
- `AuraOS-1.2-amd64.iso.sha256` — checksum
- `AuraOS-1.2-amd64.iso.asc` — firma GPG

Verifica sempre l'integrità prima di scrivere la USB:

```bash
sha256sum -c AuraOS-1.2-amd64.iso.sha256   # integrità del download
gpg --verify AuraOS-1.2-amd64.iso.asc       # autenticità (chiave AuraOS)
```

### Build più recente (CI)

GitHub → **Actions** → workflow **AuraOS Real Distro CI** → ultima run verde di `build-iso` → scarica l'artifact **`AuraOS-1.2-amd64`**.
(Gli artifact scadono dopo 30 giorni: per il download pubblico usa le **Releases**.)

## Creare la USB di avvio

```bash
# macOS: individua il disco con `diskutil list`   (es. /dev/disk2)
# Linux: individua il disco con `lsblk`           (es. /dev/sdb)

sudo tools/write-usb.sh AuraOS-1.2-amd64.iso /dev/sdX
```

Oppure con `dd`:

```bash
sudo dd if=AuraOS-1.2-amd64.iso of=/dev/sdX bs=4M status=progress && sync
```

## Installazione

1. **Avvia dal supporto**
   - **Mac:** tieni premuto `Option` (⌥) all'avvio e seleziona la USB
   - **PC:** entra nel BIOS/UEFI (F2, F12, Canc) e avvia da USB
2. Nel menu **GRUB** scegli **AuraOS** (o **Safe Mode / nomodeset** se la grafica non parte)
3. Sulla scrivania live avvia **"Installa AuraOS"** (Calamares) e segui la procedura
4. Riavvia e rimuovi la USB

Guida completa — partizionamento, dual boot con macOS, EFI e troubleshooting — in [`docs/installation.md`](docs/installation.md).

### Test in VM

```bash
qemu-system-x86_64 -cdrom distro/AuraOS-1.2-amd64.iso -m 2G -enable-kvm
```

## Aggiornamenti

AuraOS usa i consueti strumenti Debian, puntati anche al repository proprietario:

```bash
sudo apt update
sudo apt upgrade
```

In alternativa, avvia **"Aggiornamenti AuraOS"** dal menu: l'app grafica mostra gli aggiornamenti disponibili e li installa con autenticazione `pkexec`. Le patch di sicurezza critiche vengono applicate automaticamente.

## Build da sorgente

### Prerequisiti

```bash
sudo apt-get install -y \
    debootstrap squashfs-tools genisoimage xorriso syslinux-utils \
    grub-pc-bin grub-efi-amd64-bin dosfstools parted mtools \
    qemu-system-x86 qemu-utils
```

### Build

```bash
make build              # equivale a:  cd distro && sudo ./build.sh
```

Output: `distro/AuraOS-1.2-amd64.iso` (con `.sha256` e `.asc`). La build viene eseguita automaticamente via **GitHub Actions** ad ogni push su `main` e su ogni tag `v*`.

### Altri target utili

```bash
make help                    # elenco completo dei target
make packages                # costruisce solo i pacchetti .deb auraos-*
make validate                # verifica file di build, script e pacchetti
make test                    # avvia la ISO in QEMU
make release TAG=v1.2        # tag + push; la CI pubblica ISO e Release
```

## Struttura del progetto

```
AuraOS/
├── distro/                       # Sistema di build della distribuzione (prodotto principale)
│   ├── build.sh                  # Build principale: rootfs → squashfs → ISO firmata
│   ├── VERSION                   # Versione (unica fonte di verità)
│   ├── branding/                 # Logo, sfondo, temi GRUB / LightDM / Calamares / Plymouth
│   ├── boot/grub/                # Configurazione GRUB dell'ISO
│   ├── debian/                   # File copiati nel rootfs (apt, lightdm, skel, sudoers…)
│   ├── packages/base.list        # Elenco dei pacchetti della distro
│   ├── packaging/                # Pacchetti .deb auraos-* (branding, desktop, system,
│   │                             #   updater, archive-keyring)
│   └── scripts/                  # live.sh, post-install.sh
├── tools/                        # write-usb.sh, build-apt-repo.sh, auraos-gpg-setup.sh, qemu-smoke.sh
├── site/                         # Landing page e pagina del repository (GitHub Pages)
├── docs/                         # Documentazione (installazione, build, troubleshooting…)
├── .github/workflows/ci.yml      # CI: validazione, build ISO, firma e pubblicazione del repo APT
├── Makefile                      # Automazione (build, packages, apt-repo, release, validate)
├── CHANGELOG.md
├── CONTRIBUTING.md
└── LICENSE
```

## Documentazione

Tutta la documentazione è nella cartella [`docs/`](docs):

- [Installazione](docs/installation.md)
- [Guida utente](docs/user-guide.md)
- [Build](docs/build.md) · [Configurazione](docs/configuration.md) · [Kernel](docs/kernel.md) · [Filesystem](docs/filesystem.md)
- [Troubleshooting](docs/troubleshooting.md)

## Contribuire

I contributi sono benvenuti. Vedi [`CONTRIBUTING.md`](CONTRIBUTING.md) per il flusso di lavoro e le convenzioni del progetto.

## Licenza

Rilasciato sotto licenza **MIT** — vedi [`LICENSE`](LICENSE).

## Autore

**Alex Mirici** — *Web Developer*, ideatore e sviluppatore di AuraOS.

- **Sito di AuraOS:** <https://jeaders.github.io/AuraOS/>
- **Portfolio:** <https://alexmirici.netlify.app>
- **GitHub:** <https://github.com/jeaders>

© 2027 Alex Mirici · AuraOS è rilasciato sotto licenza [MIT](LICENSE).
