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
- [ ] Verificare il partizionamento **EFI** sul Mac (creazione/uso della partizione EFI corretta)
- [x] Personalizzare Calamares con branding AuraOS (logo, nome, slideshow)
- [ ] Definire la **swap** (utile sui 2 GB) e valutare **zram** sui sistemi a bassa RAM
- [ ] Sistemare utente/password: Calamares crea l'utente; rimuovere credenziali fisse di comodo nel live

### 2.4 Software preinstallato (priorità media)
- [ ] Rivedere `distro/packages/base.list`: dimensioni ISO e pacchetti pesanti (LibreOffice, GIMP) sui 2 GB
- [ ] Valutare alternative più leggere dove serve (es. editor ufficio leggero)

### 2.5 Driver e hardware specifico (priorità media)
- [ ] Testare WiFi Broadcom/Apple (`b43`/`brcm80211`) sul Mac
- [ ] Verificare luminosità, batteria (`tlp`) e ventole (`thermald`) sul MacBook
- [ ] Confermare i fallback grafici (VESA/fbdev) su GPU vecchie

### 2.6 Release e distribuzione (priorità media)
- [ ] Generare e firmare una **release** dell'ISO (checksum, note di rilascio)
- [ ] Pagina di download / istruzioni per l'utente finale
- [ ] Decidere il branch principale e unificare la CI (`real-distro` → `main`?)

### 2.7 Documentazione (priorità bassa)
- [ ] Rileggere `docs/installation.md`, `configuration.md`, `troubleshooting.md`, `user-guide.md` dopo il passaggio a LXQt/Calamares
- [ ] `docs/github-release-checklist.md` è ancora riferito al prodotto web: aggiornare o separare

### 2.8 Desktop web (prodotto separato, opzionale)
- [ ] Fix residui (`initNotepad` duplicato in `desktop/js/app.js`)
- [ ] Eventuale pubblicazione come PWA / app Electron

---

## 3. Note

- Prioritizzare **stabilità e compatibilità hardware** su nuove funzionalità
- Ogni modifica alla distro va validata (`make validate`) e, quando possibile, provata su hardware reale
- Tenere separati i due prodotti: **distro Linux** (principale) e **desktop web** (separato)
