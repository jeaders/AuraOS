# Installazione di AuraOS

Questa guida spiega come installare AuraOS sul tuo computer.

## Download

### Da GitHub Releases (versione stabile)

1. Vai su [Releases](https://github.com/jeaders/AuraOS/releases)
2. Scarica questi file:
   - `AuraOS-1.0-amd64.iso` — l'immagine
   - `AuraOS-1.0-amd64.iso.sha256` — il checksum SHA-256
   - `AuraOS-1.0-amd64.iso.asc` — la firma GPG (se presente)
3. Verifica il checksum **e**, se il file `.asc` è disponibile, anche la firma.

#### Verifica del checksum SHA-256

```bash
shasum -a 256 -c AuraOS-1.0-amd64.iso.sha256   # macOS
sha256sum   -c AuraOS-1.0-amd64.iso.sha256     # Linux
```

Deve comparire `OK`. In caso contrario la ISO è corrotta o manomessa: **non
usarla**, riscaricala.

#### Verifica della firma GPG (autenticità)

Il checksum da solo non prova *chi* ha prodotto l'immagine; la firma GPG sì.
Importa una volta la chiave pubblica di AuraOS e poi verifica:

```bash
# 1. Ottieni la chiave pubblica (dal repository o dalla Release)
curl -fsSLO https://raw.githubusercontent.com/jeaders/AuraOS/main/distro/packaging/auraos-archive-keyring/auraos-archive-keyring.pub
gpg --import auraos-archive-keyring.pub

# 2. Verifica la firma della ISO
gpg --verify AuraOS-1.0-amd64.iso.asc AuraOS-1.0-amd64.iso
```

L'output deve contenere `Good signature from "AuraOS Archive Signing Key"`.
La stessa chiave firma anche il repository APT di AuraOS (vedi più sotto).

Il **fingerprint** atteso della chiave AuraOS è:

```
57A1 873D A3FC 3887 89D4 8467 71C6 100A 5185 1284
```

Se `gpg --verify` mostra un fingerprint diverso, **non** procedere: il file è
stato manomesso o proviene da una fonte non attendibile.

### Dall'artifact della CI (build più recente)

Se non c'è ancora una release, la ISO viene costruita automaticamente ad ogni
push. Per scaricarla:

1. Vai su **Actions** → workflow **"AuraOS Real Distro CI"** → l'ultima run verde di `build-iso`
2. In fondo alla pagina, sezione **Artifacts**, scarica `AuraOS-1.0-amd64`
3. Scompatta lo zip: contiene `AuraOS-1.0-amd64.iso`, il `.sha256` e (se firmata) il `.asc`

> Gli artifact della CI scadono dopo 30 giorni. Per un download stabile usa
> sempre la pagina **Releases**.

## Preparazione USB

> Usa lo script incluso per evitare errori sul disco giusto:
> `tools/write-usb.sh AuraOS-1.0-amd64.iso <dispositivo>`

### macOS (più semplice: balenaEtcher)

1. Scarica [balenaEtcher](https://etcher.balena.io/) per macOS
2. Apri Etcher → **Flash from file** → seleziona `AuraOS-1.0-amd64.iso`
3. Seleziona la chiavetta USB come destinazione → **Flash!**

In pochi minuti la USB è pronta (Etcher smonta e verifica da solo).

### Da terminale (macOS / Linux)

```bash
# Identifica il dispositivo USB
diskutil list         # macOS  -> es. /dev/disk2
lsblk                 # Linux  -> es. /dev/sdb

# Scrivi l'ISO con lo script incluso (sostituisci il device con il TUO)
sudo tools/write-usb.sh AuraOS-1.0-amd64.iso /dev/disk2
```

In alternativa, a mano:

```bash
sudo dd if=AuraOS-1.0-amd64.iso of=/dev/sdX bs=4M status=progress && sync
```

### Windows

Usa [balenaEtcher](https://etcher.balena.io/) (consigliato) oppure [Rufus](https://rufus.ie/):
1. Seleziona l'ISO di AuraOS
2. Seleziona il dispositivo USB
3. Clicca "Flash"

> **Con Rufus** scegli la **"Modalità DD"**. L'ISO di AuraOS è *ibrida*
> (BIOS + UEFI), quindi va bene sia per PC vecchi sia per quelli nuovi.

## Avvio da USB

1. Inserisci la USB e riavvia il computer
2. Avvia dal supporto:
   - **Mac**: tieni premuto `Option` (⌥) all'avvio e seleziona la USB
   - **PC**: entra nel BIOS/UEFI (solitamente `F2`, `F12` o `Canc`) e seleziona l'avvio da USB
3. Nel menu GRUB scegli **AuraOS** (o **Safe Mode** se la grafica non parte)

## Installazione guidata (Calamares)

AuraOS si avvia in **modalità live** (ambiente LXQt). Per installarlo:

1. Sulla scrivania live apri **"Installa AuraOS"** (icona sul desktop o voce nel menu)
2. Segui la procedura guidata di **Calamares**:
   - **Lingua**
   - **Posizione / fuso orario**
   - **Tastiera**
   - **Partizionamento** (automatico o manuale)
   - **Utente** (nome, password)
   - **Riepilogo** e avvio dell'installazione
3. Al termine, riavvia e rimuovi la USB

## Partizionamento

### Installazione Automatica (consigliata)

Calamares può:
- Cancellare tutto il disco e installare AuraOS
- Installare AuraOS accanto a Windows (dual boot)
- Usare lo spazio libero esistente

### Partizionamento Manuale

Schema tipico (UEFI):

```
/dev/sda1  /boot/efi  FAT32  512MB   (solo su UEFI; su Mac è già presente)
/dev/sda2  /          ext4   Resto del disco
/dev/sda3  swap       swap   2-4GB   (utile sui sistemi con poca RAM)
```

Su sistemi **BIOS/Legacy** la partizione EFI non serve.

## Dual Boot con Windows

1. **Riduci** la partizione Windows da Windows stesso
2. **Avvia** da USB AuraOS
3. **Installa** nello spazio libero creato
4. **GRUB** rileverà automaticamente Windows

## Post-Installazione

L'elenco dei pacchetti e gli aggiornamenti sono già configurati: AuraOS usa i
repository ufficiali di Debian **più** il repository proprio di AuraOS.

```bash
sudo apt update && sudo apt upgrade
```

### Aggiornamenti automatici (solo patch di sicurezza)

AuraOS installa già `unattended-upgrades`, configurato per applicare
**solamente** gli aggiornamenti di sicurezza di Debian. Le novità di funzionalità
restano a tua scelta (nessun riavvio automatico).

### Aggiornamenti AuraOS

I componenti propri di AuraOS (branding, temi, updater, servizi di primo avvio)
sono pacchetti `auraos-*` pubblicati nel repository AuraOS:

```
https://jeaders.github.io/AuraOS/apt
```

Questo repository è già configurato nel sistema (file
`/etc/apt/sources.list.d/auraos.list`) e verificato con la chiave pubblica in
`/usr/share/keyrings/auraos-archive-keyring.gpg`. Per aggiornarli:

- **Graficamente**: apri **"Aggiornamenti AuraOS"** dal menu (menù → Sistema).
- **Da terminale**: `sudo apt update && sudo apt upgrade`

Così i componenti AuraOS si aggiornano **selettivamente**, senza reinstallare
l'intera ISO.

Anche gli elementi che prima esistevano **solo dentro l'ISO** — schermata di
**login** (LightDM), **identità** del sistema (`os-release`/`issue`), tema
**Plymouth** e branding **Calamares** — ora arrivano con lo stesso
`apt upgrade`: sono spediti dal pacchetto `auraos-system` sotto
`/usr/share/auraos/config/` e applicati ai percorsi reali al momento
dell'aggiornamento. I file che sovrascrivono percorsi già di proprietà di Debian
non possono essere posseduti da un pacchetto (dpkg non lo permette), quindi
vengono copiati dai percorsi reali da `/usr/libexec/auraos-config-apply`, lanciato
dal `postinst`; il tema Plymouth diventa attivo con `update-initramfs -u`.

> **Il menu di avvio GRUB del sistema installato resta in testo semplice.**
> Un tema grafico (sfondo + font grande) rende instabile GRUB sui Mac con EFI
> 1.10 privi di GOP — il menu va in crash al primo ridisegno e la macchina
> ritorna al firmware (rEFInd) — quindi AuraOS **non lo applica mai** lì. Il menu
> tematico esiste solo sull'ISO live, il cui core GRUB include il driver UGA
> (`efi_uga`).

### Verifica del repository AuraOS

La chiave che firma il repository è la stessa che firma le ISO. Per
controllarne l'autenticità:

```bash
# La chiave pubblica è quella spedita con il sistema
gpg --show-keys /usr/share/keyrings/auraos-archive-keyring.gpg

# La firma del repository è verificata automaticamente da apt ad ogni
# "apt update": un errore "NO_PUBKEY" o "not signed" è un campanello d'allarme.
sudo apt update
```

### Aggiungere il repository a un Debian esistente

Su un'installazione AuraOS il repository è **già** configurato: non serve fare
nulla, basta `apt update && apt upgrade`. Sulla **stessa base** Debian 13 lo si
può aggiungere a mano (es. per i pacchetti `auraos-*` su un trixie "puro"):

```bash
# 1) Chiave pubblica (controlla il fingerprint: 57A1 873D A3FC 3887 …)
curl -fsSL https://raw.githubusercontent.com/jeaders/AuraOS/main/distro/packaging/auraos-archive-keyring/auraos-archive-keyring.pub \
  | sudo gpg --dearmor -o /usr/share/keyrings/auraos-archive-keyring.gpg

# 2) Sorgente APT
echo "deb [signed-by=/usr/share/keyrings/auraos-archive-keyring.gpg] https://jeaders.github.io/AuraOS/apt trixie main" \
  | sudo tee /etc/apt/sources.list.d/auraos.list

# 3) Aggiorna l'indice: da qui gli aggiornamenti arrivano via apt
sudo apt update
```

## Installare applicazioni

AuraOS è **Debian 13**, quindi si gestisce con gli strumenti Debian standard.

### Synaptic (grafico, già installato)

Apri **Synaptic** dal menu → cerca il programma → *Segna per installazione* → *Applica*.

### apt (terminale, il più veloce)

```bash
sudo apt update                       # aggiorna l'elenco dei pacchetti
sudo apt install vlc gimp firefox-esr # installa uno o più programmi
apt search parole-chiave              # cerca un programma
sudo apt remove nome-pacchetto        # disinstalla
```

### File .deb scaricato a mano

```bash
sudo apt install ./programma.deb      # risolve anche le dipendenze
```

> Firefox, VLC, MPV e Audacity sono **già inclusi**; **LibreOffice**, **GIMP** e
> **Inkscape** si installano a richiesta con `sudo apt install` (o da Synaptic).
> Tutto il resto è a un comando di distanza.

### Applicazioni Flatpak (Flathub)

AuraOS include **Flatpak** con il negozio **Flathub** già configurato a livello
di sistema, per installare applicazioni e **giochi** moderni (in sandbox e
aggiornabili da soli) che non sono pacchettizzati in Debian. Non serve alcuna
configurazione: il remote Flathub è già presente.

```bash
flatpak remote-list                    # Flathub è già elencato (system)
flatpak search nome-app                # cerca un'applicazione
flatpak install flathub <id.app>       # installa (es. com.valvesoftware.Steam)
flatpak update                         # aggiorna tutte le app Flatpak
flatpak run <id.app>                   # avvia
```

> Le applicazioni Flatpak installate a livello di sistema compaiono
> automaticamente nel menu di LXQt.

## Troubleshooting

### USB non si avvia
- Verifica che il BIOS sia in modalità UEFI o Legacy come richiesto
- Prova a riscrivere l'USB
- Verifica l'hash SHA256 dell'ISO

### Schermata nera dopo GRUB
- Prova la modalità **"AuraOS (Safe Mode - nomodeset)"**
- Prova la modalità **"AuraOS (Text Mode)"**

### Installazione si blocca
- Verifica che ci sia spazio su disco
- Prova con il partizionamento manuale
- Verifica che il disco sia integro

## Supporto

Se hai problemi con l'installazione:
- Consulta [Troubleshooting](troubleshooting.md)
- Apri una [Issue](https://github.com/jeaders/AuraOS/issues)
- Chiedi nelle [Discussions](https://github.com/jeaders/AuraOS/discussions)
