# Piano di Implementazione - AuraOS

## Panoramica

AuraOS è una distribuzione Linux **leggera** basata su **Debian 13 "trixie" (amd64)**, con desktop **LXQt** e installer **Calamares**. L'obiettivo è funzionare su hardware datato a 64-bit (Core 2 Duo e successivi), sistemi a bassa RAM (2 GB) e Mac con EFI Apple (es. MacBook late 2008).

Questo documento elenca cosa è già stato realizzato e cosa resta da fare.

---

## 1. Stato attuale (realizzato)

### Distro
- [x] Base **Debian 13 "trixie" amd64** (`debootstrap --variant=minbase`)
- [x] Desktop **LXQt** + applicazioni di base
- [x] Installer **Calamares** (launcher su menu applicazioni e desktop live)
- [x] **GRUB** con ISO ibrida BIOS + UEFI e voci Normale / Safe Mode / Text Mode
- [x] Firmware per hardware target (`brcm80211`, `b43`, microcode, mesa)
- [x] Servizi abilitati: NetworkManager, LightDM, tlp, thermald
- [x] Branding AuraOS completo: logo, sfondo, `os-release`, login LightDM, Calamares, GRUB e Plymouth
- [x] Build automatizzata (`distro/build.sh`) + CI su GitHub Actions (branch `real-distro`)

### Sito web / prodotto separato
- [x] **AuraOS Web Desktop** (OS virtuale in HTML/CSS/JS) mantenuto come prodotto a sé

### Documentazione
- [x] README principale, README distro, guide `docs/` allineate alla distro reale

---

## 2. Da completare

### 2.1 Test su hardware reale (priorità alta)
- [ ] Avviare l'ISO su **MacBook late 2008** (verificare WiFi Broadcom, trackpad, grafica/Safe Mode)
- [ ] Installare su **PC del 2006 con 2 GB di RAM** (verificare tempi, swap, fluidità)
- [ ] Provare anche in **QEMU** (BIOS e UEFI) come test rapido

### 2.2 Pulizia e coerenza (fatta)
- [x] Rimosso l'installer legacy `distro/scripts/install.sh` (superato da Calamares); CI e Makefile aggiornati
- [x] Rimosso il tema GRUB non usato (`distro/debian/boot/grub/theme/`): il menu usa una config essenziale

### 2.3 Installazione e Calamares (priorità alta)
- [x] Partizionamento **EFI**: `distro/branding/overlay/etc/calamares/modules/partition.conf` monta la ESP su `/boot/efi` con dimensione minima 32 MiB, così la partizione EFI Apple (~200 MB) del MacBook viene **riusata** invece di essere rifiutata come "troppo piccola"
- [x] Personalizzare Calamares con branding AuraOS (logo, nome, slideshow)
- [x] **Swap + zram**: Calamares offre e pre-seleziona la swap "small" per i sistemi a 2 GB; `zram-tools` è installato e abilitato (config `distro/debian/etc/default/zramswap`)
- [x] Utente/password: l'utente **installato** è creato da Calamares (nessuna credenziale fissa); resta solo l'utente **live** `auraos` (credenziali fisse, usato per l'autologin della sessione live)

### 2.4 Software preinstallato (priorità media)
- [x] Rivedere `distro/packages/base.list`: i pacchetti pesanti (Impress, GIMP, Inkscape) sono **fuori** dall'installazione di default e spostati in un blocco "optional" commentato
- [x] Alternative più leggere: restano **LibreOffice Writer + Calc**; le app pesanti si installano a richiesta (Synaptic / `apt`)

### 2.5 Driver e hardware specifico (priorità media)
- [ ] Testare WiFi Broadcom/Apple (`b43`/`brcm80211`) sul Mac
- [ ] Verificare luminosità, batteria (`tlp`) e ventole (`thermald`) sul MacBook
- [ ] Confermare i fallback grafici (VESA/fbdev) su GPU vecchie

### 2.6 Release e distribuzione (priorità media)
- [x] Generare una **release** dell'ISO: job CI `release` (sui tag `v*` dopo `build-iso`) che allega ISO + SHA-256 a una GitHub Release con le note di rilascio; target `make release TAG=v1.0`. *(Firma GPG opzionale non ancora implementata: attualmente il checksum SHA-256.)*
- [x] Pagina di download / istruzioni per l'utente finale (`docs/installation.md`: sezioni Releases e artifact CI)
- [x] Branch principale unificato su **`main`**: `real-distro` è stato mergiato in `main` (fast-forward) e la CI ora gira su `main`

### 2.7 Documentazione (priorità bassa)
- [x] Rileggere `docs/installation.md`, `configuration.md`, `troubleshooting.md`, `user-guide.md` dopo il passaggio a LXQt/Calamares (zram ora preinstallato e documentato)
- [x] `distro/README.md` allineato alla distro reale (Impress/GIMP/Inkscape fuori dal default, zram, EFI/swap)
- [x] `docs/github-release-checklist.md` allineato alla distro (release via CI + `make release`)

### 2.8 Desktop web (prodotto separato, opzionale)
- [x] Fix residui: `initNotepad` in `desktop/js/app.js` non è più duplicato
- [ ] Eventuale pubblicazione come PWA / app Electron

---

## 3. Note

- Prioritizzare **stabilità e compatibilità hardware** su nuove funzionalità
- Ogni modifica alla distro va validata (`make validate`) e, quando possibile, provata su hardware reale
- Tenere separati i due prodotti: **distro Linux** (principale) e **desktop web** (separato)
