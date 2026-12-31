# AuraOS - Release Notes

## Version 1.2 - "Unified Lock"

**AuraOS** è una distribuzione Linux leggera e moderna basata su **Debian 13 "trixie" (64-bit)** con desktop **LXQt**. È pensata per ridare vita a computer non più supportati dai sistemi operativi moderni: vecchi PC a 64-bit, macchine a bassa RAM e Mac con EFI Apple.

### Novità in questa versione (1.2)

- **Schermata di blocco unificata**: AuraOS usa **light-locker**. Bloccare lo schermo (menu "Esci", tasto di blocco, sospensione o chiusura del coperchio) porta alle **schermate di accesso di LightDM** brandizzate AuraOS — le stesse di "chiudi sessione" — invece del vecchio `i3lock`, che non mostrava campi di login. Risolve sia il blocco manuale che non si avviava, sia il ritorno dalla sospensione senza interfaccia di accesso.
- **Footer del menu applicazioni brandizzato**: il pulsante in basso apre il **dialogo "Informazioni su AuraOS"** con il **logo AuraOS**, al posto del credito "About LXQt".
- Il sistema si identifica come **AuraOS 1.2** (`/etc/os-release`, `/etc/issue`, Calamares).
- Pacchetti: `auraos-desktop 1.1` (dipende da `light-locker`) e `auraos-system 1.5`, aggiornabili su un sistema già installato con `apt upgrade`.

### Versione precedente — 1.1 "Steady Boot"

- **Menu di avvio GRUB in testo semplice, ovunque**: rimosso il tema grafico sia dalla ISO live sia dal sistema installato. Sui Mac con EFI 1.10 privi di GOP (MacBook late 2008) il menu grafico poteva far riavviare GRUB verso il firmware.
- Corretto di conseguenza un **boot loop su MacBook late 2008** introdotto dall'aggiornamento `auraos-system`.
- `auraos-system` non spedisce più il tema GRUB e rimuove eventuali residui presenti al momento dell'aggiornamento.

### Caratteristiche principali

**Sistema operativo**
- Base **Debian 13 "trixie"** (stabile e sicura)
- **Kernel Linux 6.x** con supporto hardware legacy e moderno
- **GRUB 2** con ISO ibrida **BIOS + UEFI** e voci *Normale / Safe Mode / Text Mode*
- **LXQt** come ambiente desktop (leggero e veloce)
- **systemd** + **LightDM** con autologin nella sessione live

**Installazione**
- **Calamares**, l'installer grafico standard
- Partizionamento automatico o manuale
- **EFI**: la partizione di sistema EFI è montata su `/boot/efi` (dimensione minima 32 MiB), quindi la partizione EFI Apple (~200 MB) dei Mac viene riusata, non ricreata
- **Swap**: Calamares pre-seleziona una partizione di swap "small" per i sistemi a bassa RAM
- Voce e icona **"Installa AuraOS"** disponibili sia nel menu sia sul desktop live

**Identità visiva (branding)**
- **Logo e sfondo** AuraOS (gradiente blu → viola) su desktop, login e installer
- **GRUB, LightDM, Calamares e Plymouth** personalizzati con il brand AuraOS
- **`/etc/os-release`** identifica il sistema come *AuraOS 1.2*

**Software preinstallato**
- **Desktop:** LXQt (QTerminal, PCManFM-Qt, FeatherPad, Screengrab, qps)
- **Internet:** Firefox ESR, NetworkManager
- **Office:** qpdfview (PDF), LXImage-Qt
- **Grafica:** ImageMagick
- **Video/Audio:** VLC, MPV, Audacity, FFmpeg
- **Sviluppo:** Git, Vim, Nano, Python 3 + pip, GCC/G++
- **Giochi e app moderne:** **Flatpak** con **Flathub** già configurato (installa e aggiorna applicazioni in sandbox non presenti in Debian)
- **Utilità:** GParted, Synaptic, Hardinfo, lshw, ncdu, rclone
- **Memoria:** swap compressa **zram** (`zram-tools`, abilitata di default)

> **Nota:** per tenere l'ISO leggera e il sistema reattivo su 2 GB di RAM, **LibreOffice**, **GIMP** e **Inkscape** non sono preinstallati. Si installano a richiesta con Synaptic o `sudo apt install`.

**Compatibilità hardware**
- **GPU Intel / AMD / NVIDIA**: driver open source (mesa, intel, radeon, nouveau) + fallback VESA/fbdev
- **WiFi Broadcom / Apple**: firmware `brcm80211` e `b43`
- **Batteria e ventole**: `tlp` e `thermald`
- **RAM**: da 2 GB in su (4 GB consigliati)

**Aggiornamenti**
- **Repository APT AuraOS** firmato GPG (`https://jeaders.github.io/AuraOS/apt`): i componenti `auraos-*` (branding, temi, updater, servizi) si aggiornano da soli con `apt upgrade`, senza reinstallare l'ISO
- **Aggiornamenti automatici di sicurezza** di Debian via `unattended-upgrades` (solo patch di sicurezza, nessun riavvio automatico)
- App grafica **"Aggiornamenti AuraOS"** nel menu per controllare e installare gli aggiornamenti
- ISO firmata GPG oltre al checksum SHA-256, verificabile con la chiave pubblica di AuraOS

### Requisiti di sistema

| | Minimi | Consigliati |
|---|---|---|
| CPU | x86_64 (64-bit obbligatorio) | Intel Core 2 Duo o superiore |
| RAM | 2 GB | 4 GB o più |
| Disco | 16 GB | SSD 32 GB+ |
| Firmware | BIOS o UEFI | UEFI |

> **Nota:** Debian 13 non supporta più l'installazione su CPU a 32-bit (i386). Serve una CPU **a 64-bit**.

### Installazione

1. Scarica l'ISO da GitHub Releases e verifica il checksum SHA256.
2. Scrivi l'ISO su una USB:
   ```bash
   sudo dd if=AuraOS-1.2-amd64.iso of=/dev/sdX bs=4M status=progress && sync
   ```
3. Avvia dal supporto (su Mac tieni premuto `Option`/⌥), scegli **AuraOS** nel menu GRUB.
4. Sulla scrivania live avvia **"Installa AuraOS"** (Calamares) e segui la procedura.
5. Riavvia e rimuovi la USB.

### Known Issues

- Su **Mac** conviene usare la voce **"AuraOS (Safe Mode - nomodeset)"** se la grafica non parte correttamente.
- Su **2 GB di RAM** conviene usare Firefox con poche schede aperte: il browser è il programma più pesante.
- Il supporto WiFi su alcuni hardware Broadcom/Apple può richiedere il firmware non-free incluso nell'ISO.

### Supporto

- Documentazione: https://github.com/jeaders/AuraOS/wiki
- Issues: https://github.com/jeaders/AuraOS/issues
- Discussioni: https://github.com/jeaders/AuraOS/discussions

### Credits

AuraOS è rilasciato come software open source sotto licenza MIT.

---

**Nota:** Il progetto è in fase di sviluppo attivo: riporta eventuali bug o problemi.
