# Risoluzione Problemi - AuraOS

Questa guida aiuta a risolvere i problemi più comuni con AuraOS.

## Problemi di Boot

### GRUB non si avvia

**Sintomi**: Il computer si avvia direttamente in AuraOS o mostra errore GRUB

**Soluzioni**:
1. Ripristina GRUB da live USB (solo su **PC normale**):
   ```bash
   sudo mount /dev/sda1 /mnt
   sudo grub-install --boot-directory=/mnt/boot /dev/sda
   sudo update-grub
   ```
   > **Mac (EFI Apple):** non usare mai `grub-install`, riscrive la partizione EFI
   > e puo rompere l'avvio di macOS/rEFInd. Sui Mac limita la riparazione a
   > `chroot` + `update-grub` dopo aver montato la ESP esistente su `/boot/efi`
   > senza riformattarla.

### Schermata nera dopo GRUB

**Sintomi**: Schermata nera o vuota dopo il menu GRUB

**Soluzioni**:
1. Prova **AuraOS (Safe Mode - nomodeset)** da GRUB
2. Prova **AuraOS (Text Mode)** da GRUB
3. Modifica i parametri di boot in GRUB premendo `e` sulla voce:
   ```
   linux /live/vmlinuz boot=live nomodeset live-media-path=/live
   ```

### Kernel Panic

**Sintomi**: Messaggio "Kernel panic" durante il boot

**Soluzioni**:
1. Verifica che l'ISO non sia corrotta (ricontrolla il checksum)
2. Prova a buildare l'ISO di nuovo
3. Verifica i parametri di boot

## Problemi di Sistema

### Il desktop non si carica

**Sintomi**: Schermata vuota dopo il login

**Soluzioni**:
1. Premi `Ctrl+Alt+F2` per aprire un terminale testuale
2. Riavvia il display manager:
   ```bash
   sudo systemctl restart lightdm
   ```
3. Verifica che la sessione LXQt sia installata:
   ```bash
   which startlxqt
   ```
4. Se hai schermo nero all'avvio grafico, riavvia con **Safe Mode (nomodeset)**

### Audio non funziona

**Sintomi**: Nessun suono dal sistema

**Soluzioni**:
1. Apri il mixer e verifica le uscite:
   ```bash
   pavucontrol-qt
   ```
2. Verifica i dispositivi audio riconosciuti:
   ```bash
   aplay -l
   ```
3. Verifica che il server audio (PipeWire/PulseAudio) sia attivo:
   ```bash
   systemctl --user status pipewire
   ```

### Rete non funziona

**Sintomi**: Nessuna connessione di rete

**Soluzioni**:
1. Verifica che NetworkManager sia attivo:
   ```bash
   systemctl status NetworkManager
   ```
2. Riavvia NetworkManager:
   ```bash
   sudo systemctl restart NetworkManager
   ```
3. Verifica le interfacce di rete:
   ```bash
   ip a
   ```
4. Prova a connetterti manualmente:
   ```bash
   sudo dhclient eth0
   ```

### WiFi non funziona

**Sintomi**: WiFi non viene rilevato

**Soluzioni**:
1. Verifica che il modulo WiFi sia caricato:
   ```bash
   lspci -k | grep -iA3 network
   ```
2. Installa firmware mancanti (per Intel e per schede generiche):
   ```bash
   sudo apt install firmware-linux firmware-iwlwifi
   ```
3. **MacBook (Broadcom)**: AuraOS include `firmware-brcm80211` e `firmware-b43-installer`.
   Se il WiFi non si attiva, prova:
   ```bash
   sudo apt install firmware-b43-installer
   sudo modprobe -r b43 && sudo modprobe b43
   ```
4. Riavvia il sistema

### Bluetooth non funziona

**Sintomi**: Dispositivi Bluetooth non rilevati

**Soluzioni**:
1. Verifica che Bluetooth sia attivo:
   ```bash
   systemctl status bluetooth
   ```
2. Riavvia il servizio:
   ```bash
   sudo systemctl restart bluetooth
   ```

## Problemi di Hardware

### Touchpad non funziona

**Sintomi**: Il touchpad non risponde

**Soluzioni**:
1. Verifica che sia riconosciuto:
   ```bash
   xinput list
   ```
2. Abilita il touchpad:
   ```bash
   xinput enable <id-touchpad>
   ```
3. **MacBook**: il touchpad usa il driver `bcm5974`, incluso nel kernel Debian standard.
   Se non risponde, verifica che i pacchetti `xserver-xorg-input-libinput` siano presenti.

### Schermo esterno non funziona

**Sintomi**: Monitor esterno non rilevato

**Soluzioni**:
1. Verifica le connessioni fisiche
2. Configura gli schermi con lo strumento LXQt:
   ```bash
   lxqt-config-monitor
   ```
3. In alternativa da terminale:
   ```bash
   xrandr --auto
   xrandr --output HDMI-1 --auto --right-of eDP-1
   ```

### Stampante non funziona

**Sintomi**: La stampante non stampa

**Soluzioni**:
1. Installa CUPS:
   ```bash
   sudo apt install cups
   sudo systemctl enable --now cups
   ```
2. Aggiungi la stampante dalla pagina http://localhost:631 oppure dalle
   impostazioni di stampa

## Problemi di Prestazioni

### Sistema lento

**Sintomi**: AuraOS risponde lentamente

**Soluzioni**:
1. Verifica l'uso della CPU:
   ```bash
   top
   ```
   (oppure apri **Qps**, il monitor di processi di LXQt)
2. Verifica l'uso della memoria:
   ```bash
   free -h
   ```
3. Disabilita compositor ed effetti in **Centro di controllo LXQt → Aspetto**
4. Chiudi app non necessarie
5. Aumenta la swap o attiva **zram** (vedi sotto)

### Swap compressa (zram)

AuraOS include **zram** già attiva di default (utile sui PC con 2 GB di RAM).

```bash
zramctl                       # mostra i device zram attivi
systemctl status zramswap     # stato del servizio
free -h                       # uso di RAM e swap
```

Se il servizio non fosse attivo:

```bash
sudo systemctl enable --now zramswap
```

### Grafica lenta

**Sintomi**: Animazioni a scatti, interfaccia lenta

**Soluzioni**:
1. Disabilita il compositor in **Centro di controllo LXQt → Aspetto**
2. Verifica il driver grafico in uso:
   ```bash
   lspci -k | grep -iA3 vga
   ```
3. Su schede NVIDIA vecchie, se la grafica è instabile, avvia con **nomodeset**
   (driver `nouveau`).

## Problemi di Spazio

### Disco pieno

**Sintomi**: Impossibile salvare file, sistema lento

**Soluzioni**:
1. Verifica lo spazio:
   ```bash
   df -h
   ```
2. Pulisci la cache dei pacchetti e dei file temporanei:
   ```bash
   sudo apt clean
   rm -rf ~/.cache/*
   ```
3. Rimuovi pacchetti non necessari:
   ```bash
   sudo apt autoremove
   ```

### Swap piena

**Sintomi**: Sistema molto lento, swap al 100%

**Soluzioni**:
1. Aumenta la dimensione della swap
2. Attiva zram per una swap compressa più efficiente
3. Chiudi applicazioni che usano molta memoria

## Problemi di Installazione

### Installazione si blocca

**Sintomi**: L'installatore (Calamares) si blocca a una certa percentuale

**Soluzioni**:
1. Verifica che l'ISO non sia corrotta
2. Verifica che il disco sia funzionante
3. Prova installazione da USB 2.0 invece che 3.0
4. Prova partizionamento manuale nella procedura di Calamares

### GRUB non rileva Windows (dual boot)

**Sintomi**: Dopo l'installazione in dual boot, Windows non appare nel menu GRUB

**Soluzioni**:
1. Assicurati che `os-prober` sia installato (incluso in AuraOS)
2. Monta la partizione Windows:
   ```bash
   sudo mount /dev/sda2 /mnt
   ```
3. Aggiorna GRUB:
   ```bash
   sudo update-grub
   ```

## Reset e Ripristino

### Ripristina la sessione LXQt

Per ripristinare le impostazioni del desktop ai valori predefiniti:

```bash
mv ~/.config/lxqt ~/.config/lxqt.bak
```

Poi esci e rientra: al prossimo login LXQt ricrea i file di configurazione.

### Reinstallazione

Per reinstallare AuraOS:

1. Avvia dalla USB live di AuraOS
2. Lancia **Calamares** (parte automaticamente dal desktop live)
3. In fase di partizionamento puoi scegliere il partizionamento manuale per
   preservare la partizione `/home` e reinstallare solo il sistema

## Ottenere Aiuto

Se non riesci a risolvere il problema:

1. **Consulta la documentazione**: https://github.com/jeaders/AuraOS/wiki
2. **Cerca nelle issues**: https://github.com/jeaders/AuraOS/issues
3. **Chiedi aiuto**: https://github.com/jeaders/AuraOS/discussions
4. **Riporta un bug**: https://github.com/jeaders/AuraOS/issues/new

Quando riporti un bug, includi:
- Versione di AuraOS
- Modello del computer
- Output di `dmesg`
- Log di sistema: `/var/log/syslog`
- Descrizione dettagliata del problema
