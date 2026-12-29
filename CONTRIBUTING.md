# Contribuire ad AuraOS

Grazie per il tuo interesse in AuraOS! Questo documento spiega come proporre
modifiche, testare il tuo lavoro e rispettare le convenzioni del progetto.

## Flusso di lavoro

1. **Fork** del repository (o crea un branch se hai accesso in scrittura)
2. Crea un branch descrittivo:
   ```bash
   git checkout -b feature/nome-feature
   # oppure:  fix/descrizione-bug  ·  docs/aggiornamento-guida
   ```
3. Applica le modifiche e verifica che tutto passi (vedi *Build e test*)
4. Commit con un messaggio chiaro (vedi *Convenzioni*)
5. **Push** del branch e apertura di una **Pull Request** verso `main`

## Prerequisiti di build

La build dell'ISO richiede Debian/Ubuntu con i tool di build installati:

```bash
sudo apt-get install -y \
    debootstrap squashfs-tools genisoimage xorriso syslinux-utils \
    grub-pc-bin grub-efi-amd64-bin dosfstools parted mtools \
    qemu-system-x86 qemu-utils
```

## Build e test

Tutta l'automazione passa dal `Makefile`:

```bash
make help                    # elenco dei target disponibili
make validate                # verifica file di build, script e pacchetti (veloce)
make packages                # costruisce solo i pacchetti .deb auraos-*
make build                   # build completa dell'ISO (richiede root)
make test                    # avvia la ISO in QEMU
make apt-repo                # assembla (e firma) il repo APT
```

Esegui **sempre `make validate`** prima di aprire una Pull Request: controllo di
sintassi di tutti gli script, esistenza dei file critici e coerenza dei pacchetti.

## Struttura del progetto

```
AuraOS/
├── distro/                       # Sistema di build della distribuzione (prodotto principale)
│   ├── build.sh                  # Build principale: rootfs → squashfs → ISO firmata
│   ├── VERSION                   # Versione (unica fonte di verità)
│   ├── branding/                 # Logo, sfondo, temi GRUB / LightDM / Calamares / Plymouth
│   ├── boot/grub/                # Configurazione GRUB dell'ISO
│   ├── debian/                   # File copiati nel rootfs (apt, lightdm, skel, sudoers…)
│   ├── packages/base.list        # Elenco dei pacchetti della distribuzione
│   ├── packaging/                # Pacchetti .deb auraos-* (branding, desktop, system,
│   │                             #   updater, archive-keyring)
│   └── scripts/                  # live.sh, post-install.sh
├── tools/                        # write-usb.sh, build-apt-repo.sh, auraos-gpg-setup.sh, qemu-smoke.sh
├── docs/                         # Documentazione
├── .github/workflows/ci.yml      # CI: validazione, build ISO, firma e pubblicazione del repo APT
└── Makefile                      # Automazione (build, packages, apt-repo, release, validate)
```

## Convenzioni

### Script shell

- Ogni script inizia con `set -euo pipefail`.
- **Nei blocchi `chroot … bash -c "…"` di `build.sh`** usa `\"` per un doppio
  apice letterale e `\$` per un dollaro letterale: **mai un `"` nudo**. Un apice
  non escapato — anche dentro un commento — chiude la stringa in anticipo, il
  chroot esegue solo le righe precedenti ed esce comunque con codice `0`
  (`bash -n` non lo rileva).
- Verifica sempre i file critici dopo una fase di installazione (guardie esplicite).

### Pacchetti `.deb` (`distro/packaging/`)

- I pacchetti sono costruiti a mano con `dpkg-deb` (`build-packages.sh`).
- **Regola fondamentale:** due pacchetti non possono possedere lo stesso percorso.
  Nei `.deb` metti solo file con percorso *namespaced* AuraOS.
- I pacchetti devono dichiarare le proprie dipendenze (es. `auraos-updater`
  dipende da `python3-pyqt6`, `pkexec`, `lxqt-policykit`).

### Commit

- Messaggi in stile [Conventional Commits](https://www.conventionalcommits.org/):
  `feat: …`, `fix: …`, `docs: …`, `chore: …`.
- Un commit = un cambiamento logico e coerente.

### Documentazione

- Aggiorna `docs/` (e `README.md`) quando cambi comportamento, requisiti o flusso di build.
- Annota le modifiche rilevanti in [`CHANGELOG.md`](CHANGELOG.md).

## Segnalare bug e proporre idee

- **Bug e richieste:** apri una *Issue* su
  <https://github.com/jeaders/AuraOS/issues>.
- **Domande e discussioni:** usa
  <https://github.com/jeaders/AuraOS/discussions>.
- Per i bug hardware, indica modello della macchina, CPU, RAM e il log del
  problema (se possibile, l'output di `dmesg`).

## Licenza

Contribuendo accetti che i tuoi contributi vengano rilasciati sotto la licenza
**MIT** del progetto (vedi [`LICENSE`](LICENSE)).
