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

### Su Linux/macOS

```bash
# Identifica il dispositivo USB
lsblk                 # Linux
diskutil list         # macOS

# Scrivi l'ISO (sostituisci il device con il TUO, es. /dev/sdb oppure /dev/disk2)
sudo tools/write-usb.sh AuraOS-1.0-amd64.iso /dev/sdb
```

In alternativa, a mano:

```bash
sudo dd if=AuraOS-1.0-amd64.iso of=/dev/sdX bs=4M status=progress && sync
```

### Su Windows

Usa [Rufus](https://rufus.ie/) o [balenaEtcher](https://www.balena.io/etcher/):
1. Seleziona l'ISO di AuraOS
2. Seleziona il dispositivo USB
3. Clicca "Flash"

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
