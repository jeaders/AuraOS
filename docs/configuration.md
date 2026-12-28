# Configurazione di AuraOS

Questa guida spiega come personalizzare e configurare AuraOS dopo l'installazione.
AuraOS usa il desktop **LXQt**: quasi tutte le impostazioni si trovano nel
**Centro di controllo LXQt** (menu *Applicazioni → Preferenze → Centro di controllo LXQt*)
o nel **Pannello delle preferenze** della sessione.

## Aspetto

### Tema e stile

LXQt usa uno stile basato su Qt e un gestore di finestre (Openbox). Puoi cambiare:

- **Stile (widget Qt)** — come appaiono pulsanti, menu e campi di testo
- **Font** — tipo e dimensione del carattere dell'interfaccia
- **Icone** — set di icone del sistema
- **Decorazioni finestre** — tema dei bordi e delle barre del titolo (Openbox)

Per cambiarli:

1. Apri **Centro di controllo LXQt → Aspetto** (o esegui `lxqt-config-appearance`)
2. Scegli lo stile, il font, le icone e il tema delle decorazioni
3. Le modifiche si applicano subito

I temi extra si installano dai pacchetti Debian (es. `lxqt-themes`, oppure temi Qt/Openbox).

### Sfondo del desktop

Lo sfondo è gestito da **PCManFM-Qt** in modalità desktop:

1. Clic destro sul desktop → **Preferenze desktop** (o esegui `pcmanfm-qt --desktop-pref`)
2. Vai alla scheda **Aspetto**
3. Scegli un'immagine da `/usr/share/backgrounds/` o un tuo file personale

### Pannello

Il **pannello LXQt** (barra delle applicazioni) contiene menu, avvio rapido,
area di notifica e orologio.

1. Clic destro sul pannello → **Configura pannello**
2. Puoi aggiungere/rimuovere widget, cambiarne la posizione e la disposizione
3. Per una barra delle applicazioni completa: **Configura pannello → Widget → Aggiungi → Taskbar**

## Sistema

### Aggiornamenti

AuraOS è basato su Debian 13 "trixie" e riceve aggiornamenti dai repository Debian:

```bash
sudo apt update && sudo apt upgrade
```

Per gli aggiornamenti di sicurezza automatici puoi installare `unattended-upgrades`
e configurarlo con `sudo dpkg-reconfigure unattended-upgrades`.

### Backup

AuraOS non include uno strumento di backup dedicato. Puoi usare gli strumenti standard:

- **rclone** (già incluso) per sincronizzare su cloud o dischi esterni
- `rsync` per copie locali, ad esempio:
  ```bash
  rsync -av --delete ~/Documenti/ /media/utente/backup/Documenti/
  ```

### Lingua e tastiera

1. Apri **Centro di controllo LXQt → Lingua e formato** (o esegui `lxqt-config-locale`)
2. Imposta lingua, fuso orario e formato numerico/date
3. Per la lingua di sistema puoi anche usare `sudo dpkg-reconfigure locales`

### Data e ora

1. Apri **Centro di controllo LXQt → Data e ora** (o esegui `lxqt-config-datetime`)
2. Abilita la sincronizzazione automatica via rete (NTP) se desiderato

### Monitor

1. Apri **Centro di controllo LXQt → Monitor** (o esegui `lxqt-config-monitor`)
2. Configura risoluzione, disposizione degli schermi e frequenza di aggiornamento

## Rete

### Connessione WiFi

AuraOS usa **NetworkManager**, con il suo applet nel pannello:

1. Clicca sull'icona di rete nel pannello dell'area di notifica
2. Seleziona la rete WiFi e inserisci la password

In alternativa da terminale:

```bash
nmcli device wifi list
nmcli device wifi connect "NomeRete" password "password"
```

### Connessione Ethernet

La connessione Ethernet viene gestita automaticamente via DHCP da NetworkManager.

### Condivisione file

Per condividere file in rete, installa e configura gli strumenti Samba:

```bash
sudo apt install samba
```

Poi configura le cartelle condivise in `/etc/samba/smb.conf`. AuraOS non include
un pannello grafico di condivisione predefinito.

## Sicurezza

### Password utente

Da terminale:

```bash
passwd
```

Per creare o modificare altri utenti:

```bash
sudo adduser nuovo_utente
sudo passwd nuovo_utente
```

### Accesso al sistema

AuraOS usa **LightDM** come display manager con sessione **LXQt**. Puoi scegliere
la sessione (LXQt, altra sessione installata) dal menu del display manager al login.

### Firewall

AuraOS non installa un firewall attivo di default. Se desideri attivarlo:

```bash
sudo apt install ufw
sudo ufw enable
```

## Applicazioni

### Installare applicazioni

Da terminale:

```bash
sudo apt install <nome-pacchetto>
```

Oppure graficamente con **Synaptic** (incluso nel menu *Applicazioni → Sistema*).

### Disinstallare applicazioni

```bash
sudo apt remove <nome-pacchetto>
sudo apt autoremove
```

## Personalizzazione avanzata

### Tema personale

AuraOS usa temi standard Qt/Openbox, quindi puoi installare o creare temi in
`~/.local/share/themes/` (temi Qt) o `~/.themes/` (temi GTK/Openbox) e
selezionarli poi dal **Centro di controllo LXQt → Aspetto**.

### Script personali

Puoi aggiungere script in:

- `~/.local/bin/` — script dell'utente (assicurati che sia nel `PATH`)
- `/usr/local/bin/` — script di sistema (richiede privilegi root)

### Applicazioni all'avvio

1. Apri **Centro di controllo LXQt → Sessione → Applicazioni all'avvio**
2. Aggiungi o rimuovi programmi da avviare automaticamente

## Ottimizzazione

### Prestazioni su PC vecchi

Per alleggerire il sistema su macchine con poca RAM:

1. Disabilita il compositor di Openbox (effetti di trasparenza e ombre)
2. Usa uno stile Qt semplice e uno sfondo non animato
3. Riduci il numero di widget nel pannello
4. Limita le applicazioni all'avvio (vedi sopra)
5. Evita applicazioni pesanti (LibreOffice, GIMP) se hai meno di 4 GB di RAM

### Memoria e swap

AuraOS è pensata per sistemi con 2–4 GB di RAM, e ne gestisce la memoria in due modi:

- **zram** (swap compressa in RAM) è **già installata e attiva**: il pacchetto
  `zram-tools` abilita il servizio `zramswap`, configurato in
  `/etc/default/zramswap` (algoritmo `lz4`, 50% della RAM, priorità alta).
  Verifica lo stato con:
  ```bash
  zramctl
  systemctl status zramswap
  ```
- **Swap su disco**: durante l'installazione Calamares pre-seleziona una
  partizione di swap "small". Controlla con `swapon --show` o `free -h`.

zram ha priorità più alta della swap su disco, quindi viene usata per prima:
questo riduce l'usura e migliora la reattività sui PC più vecchi e sui MacBook
con RAM limitata.

### Energia

Per risparmiare batteria sui portatili (incluso MacBook):

- **TLP** è installato di default e ottimizza automaticamente i consumi
- Riduci la luminosità dello schermo
- Disabilita WiFi/Bluetooth quando non li usi

## Risoluzione Problemi

### Problemi comuni

**Audio non funziona**

```bash
pavucontrol-qt
```

Controlla che l'uscita audio corretta sia selezionata (Mixer di sistema).

**Rete non funziona**

```bash
sudo systemctl restart NetworkManager
```

**Grafica lenta o schermo nero**

Avvia con l'opzione **Safe Mode (nomodeset)** dal menu GRUB, oppure installa i
driver grafici appropriati (`xserver-xorg-video-nouveau` per NVIDIA, driver
Intel/AMD già inclusi).

**Il desktop non parte**

```bash
sudo systemctl restart lightdm
```

### Reset della sessione

Per ripristinare le impostazioni di LXQt ai valori predefiniti:

```bash
mv ~/.config/lxqt ~/.config/lxqt.bak
```

Poi esci e rientra: al successivo login LXQt ricrea i file di configurazione.

## Supporto

- [Documentazione](https://github.com/jeaders/AuraOS/wiki)
- [Issues](https://github.com/jeaders/AuraOS/issues)
- [Discussions](https://github.com/jeaders/AuraOS/discussions)
