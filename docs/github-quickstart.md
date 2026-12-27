# Guida Rapida - Push su GitHub

Questa guida spiega come caricare AuraOS su GitHub.

## Prerequisiti

- Account GitHub
- Git installato
- Repository creata: https://github.com/jeaders/AuraOS

## Passaggi

### 1. Clona il repository (se non l'hai già fatto)

```bash
git clone https://github.com/jeaders/AuraOS.git
cd AuraOS
```

### 2. Aggiungi i file di AuraOS

Copia i sorgenti di AuraOS nella cartella del repository (se non ci sei già):

```bash
cp -r /percorso/dei/sorgenti/* /path/to/AuraOS/
```

### 3. Configura Git

```bash
git config user.name "Tuo Nome"
git config user.email "tua-email@example.com"
```

### 4. Aggiungi i file

```bash
git add .
```

### 5. Commit

```bash
git commit -m "Initial release: AuraOS 1.0.0 - First Light"
```

### 6. Push

```bash
git branch -M main
git remote add origin https://github.com/jeaders/AuraOS.git
git push -u origin main
```

## Struttura della Repository

Dopo il push, la struttura sarà:

```
AuraOS/
├── distro/               # Sistema di build della distro (sorgente principale)
├── desktop/              # Desktop web AuraOS (prodotto separato)
├── docs/                 # Documentazione
├── .github/workflows/    # CI/CD
├── README.md
├── LICENSE
├── CONTRIBUTING.md
├── CHANGELOG.md
├── RELEASE_NOTES.md
├── Makefile
└── package.json
```

## Note Importanti

- Gli artifact di build (`.iso`) sono in `.gitignore` e non vengono caricati
- Nel repository stanno i **sorgenti** della distro, non gli artifact
- Le release vengono create separatamente con gli ISO compilati

## Creazione della Release

Quando sei pronto per rilasciare AuraOS:

1. Vai su GitHub > Releases
2. Clicca "Draft a new release"
3. Seleziona il tag `v1.0.0`
4. Titolo: `AuraOS 1.0.0 - First Light`
5. Carica gli artifact:
   - `AuraOS-1.0-amd64.iso`
   - `AuraOS-1.0-amd64.iso.sha256`
6. Pubblica la release

## Topics

Aggiungi questi topics alla repository:
- `linux`
- `distribution`
- `educational`
- `desktop`
- `operating-system`
- `grub`
- `kernel`
- `html`
- `css`
- `javascript`
- `electron`
- `debian`

## Description

```
AuraOS - Lightweight Linux Distribution for Old PCs

A lightweight, modern Linux distribution based on Debian 13 "trixie"
with the LXQt desktop and the Calamares installer. Designed for old
64-bit hardware, low-RAM machines and Apple Macs.

Ready for everyday use on computers that modern operating systems
no longer support.
```

## Prossimi Passi

Dopo il push iniziale:
1. Abilita GitHub Actions (già configurato)
2. Crea la prima release
3. Aggiungi screenshot
4. Aggiorna la descrizione e i topics
5. Condividi con la community!

## Supporto

Se hai problemi con il push:
- Consulta [CONTRIBUTING.md](CONTRIBUTING.md)
- Apri una [Issue](https://github.com/jeaders/AuraOS/issues)
