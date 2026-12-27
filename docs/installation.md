# Installazione di AuraOS

Questa guida spiega come installare AuraOS sul tuo computer.

## Download

### Da GitHub Releases (versione stabile)

1. Vai su [Releases](https://github.com/jeaders/AuraOS/releases)
2. Scarica `AuraOS-1.0-amd64.iso` e `AuraOS-1.0-amd64.iso.sha256`
3. Verifica il checksum:
   ```bash
   shasum -a 256 -c AuraOS-1.0-amd64.iso.sha256   # macOS
   sha256sum   -c AuraOS-1.0-amd64.iso.sha256     # Linux
   ```

### Dall'artifact della CI (build più recente)

Se non c'è ancora una release, la ISO viene costruita automaticamente ad ogni
push. Per scaricarla:

1. Vai su **Actions** → workflow **"AuraOS Real Distro CI"** → l'ultima run verde di `real-distro`
2. In fondo alla pagina, sezione **Artifacts**, scarica `AuraOS-1.0-amd64`
3. Scompatta lo zip: contiene `AuraOS-1.0-amd64.iso` e `AuraOS-1.0-amd64.iso.sha256`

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

```bash
sudo apt update && sudo apt upgrade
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

> Le applicazioni più comuni (Firefox, LibreOffice, VLC, GIMP, Inkscape, …) sono
> **già incluse**. Tutto il resto è a un `sudo apt install` di distanza.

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
