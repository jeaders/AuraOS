# Guida Utente - AuraOS

Benvenuto in **AuraOS**, una distribuzione Linux leggera basata su Debian 13 "trixie"
con desktop **LXQt**, pensata per funzionare bene anche su PC datati.

## Primo Avvio

1. **Boot**: All'accensione, dal menu GRUB seleziona **AuraOS** e premi INVIO (oppure attendi 10 secondi)
2. **Login**: Inserisci l'utente e la password scelti durante l'installazione nella schermata di **LightDM**
3. **DESKTOP LXQt**: Dopo il login si carica il desktop LXQt con il suo pannello

> Se la grafica non si carica (schermo nero), scegli **AuraOS (Safe Mode - nomodeset)** dal menu GRUB.
> Se preferisci un ambiente testuale, scegli **AuraOS (Text Mode)**.

## Il desktop LXQt

L'interfaccia è volutamente essenziale per consumare poca RAM:

- **Pannello** — barra principale con menu applicazioni, avvio rapido, area di notifica e orologio
- **Menu applicazioni** — clicca sul pulsante del menu (icona a sinistra nel pannello) per tutte le app
- **Desktop** — gestito da PCManFM-Qt in modalità desktop (icone e sfondo)

### Finestre

- **Sposta**: Trascina la barra del titolo
- **Ridimensiona**: Trascina gli angoli o i bordi
- **Minimizza / Massimizza / Chiudi**: Usa i pulsanti sulla barra del titolo
- **Passa da una finestra all'altra**: Clicca sul pulsante della taskbar nel pannello, oppure `Alt+Tab`

### Ricerca rapida

Clicca sull'icona del menu e inizia a digitare: il menu LXQt cerca le applicazioni man mano.

## Applicazioni incluse

### File Manager — PCManFM-Qt

- Naviga tra cartelle e file con doppio clic
- Crea nuove cartelle e file, rinomina, copia, sposta
- Cestino con ripristino
- Clic destro sul file per il menu contestuale (apri con, estrai archivio, ecc.)

### Terminale — QTerminal

- Comandi base: `ls`, `cd`, `mkdir`, `rm`, `cp`, `mv`
- Comandi avanzati: `find`, `grep`, `cat`, `echo`
- Aiuto: digita `man <comando>` per il manuale

### Editor di testo — FeatherPad

- Semplice e leggero per scrivere note e file di testo
- Evidenziazione della sintassi per i formati più comuni

### Browser

- **Firefox ESR** è incluso per navigare nel web
- Cronologia, preferiti e download manager integrati

### Office

- **qpdfview** per leggere i PDF
- Per documenti, fogli di calcolo e presentazioni installa **LibreOffice** quando ti serve: `sudo apt install libreoffice` (o da Synaptic/Flathub)
- Su PC con 2 GB di RAM evita di tenere aperte più applicazioni pesanti insieme

### Grafica

- **GIMP** per la modifica di immagini
- **Inkscape** per la grafica vettoriale
- **LXImage-Qt** per visualizzare rapidamente le immagini

### Multimedia

- **VLC** e **MPV** per la riproduzione audio/video
- **Audacity** per la registrazione e l'editing audio
- **Pavucontrol-Qt** per gestire i dispositivi e i volumi

### Sistema e impostazioni

- **Centro di controllo LXQt** — tutte le impostazioni del desktop (aspetto, rete, monitor, ecc.)
- **Synaptic** — gestione grafica dei pacchetti
- **GParted** — gestione delle partizioni e dei dischi
- **Qps** — monitor di processi e risorse (CPU, RAM)

## Personalizzazione di base

### Cambiare sfondo

1. Clic destro sul desktop → **Preferenze desktop**
2. Scegli un'immagine da `/usr/share/backgrounds/` o un tuo file

### Cambiare aspetto

1. Apri **Centro di controllo LXQt → Aspetto** (`lxqt-config-appearance`)
2. Scegli stile, font e icone

Per tutte le opzioni vedi [configuration.md](configuration.md).

## Tips & Tricks

- **Cronologia comandi nel terminale**: usa freccia su/giù in QTerminal
- **Spazi di lavoro**: passa tra i desktop virtuali con `Ctrl+Alt+Freccia`
- **Orologio**: clicca l'orologio nel pannello per data e ora
- **Notifiche**: passaci sopra col mouse o clicca l'area di notifica nel pannello
- **Poca RAM?**: evita di tenere aperte più applicazioni pesanti contemporaneamente
  e considera di attivare **zram** (vedi [configuration.md](configuration.md))

## Risoluzione Problemi

### Il desktop non si carica

- Riavvia con **Safe Mode (nomodeset)** dal menu GRUB
- Oppure apri un terminale con `Ctrl+Alt+F2` e riavvia la sessione:
  ```bash
  sudo systemctl restart lightdm
  ```

### Audio non funziona

- Apri **Pavucontrol-Qt** e verifica che l'uscita corretta sia selezionata
- Controlla che i canali non siano in muto

### Rete non funziona

- Clicca l'icona di rete nel pannello e riconnettiti
- Da terminale: `sudo systemctl restart NetworkManager`

### Prestazioni lente

- Chiudi le app che non stai usando
- Disabilita il compositor e gli effetti in **Centro di controllo LXQt → Aspetto**
- Prova **Text Mode** dal menu GRUB se la grafica è troppo lenta

Per altri problemi vedi [troubleshooting.md](troubleshooting.md).

## Supporto

- Documentazione: https://github.com/jeaders/AuraOS/wiki
- Issues: https://github.com/jeaders/AuraOS/issues
- Discussioni: https://github.com/jeaders/AuraOS/discussions

## Licenza

AuraOS è rilasciato sotto licenza MIT. Vedi il file LICENSE per i dettagli.
