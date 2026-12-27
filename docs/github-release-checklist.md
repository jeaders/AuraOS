# Checklist per il rilascio su GitHub

Checklist per pubblicare una release di **AuraOS** (la distribuzione Linux).

## Prima del push

- [x] Aggiornata la documentazione in `docs/` alla direzione Debian 13 (trixie) + LXQt + Calamares
- [x] Allineati gli script di build in `distro/` (`build.sh`, `scripts/live.sh`, `scripts/post-install.sh`)
- [x] Aggiornato il `Makefile` ai target `build` / `validate`
- [x] Aggiornato `.github/workflows/ci.yml`
- [x] Creati `.gitignore`, `LICENSE`, `CONTRIBUTING.md`
- [x] Rimossa la vecchia pipeline (`scripts/`, `kernel/`, `boot/`, `rootfs/`)

## Build dell'ISO

- [ ] Ambiente di build Debian 13 (o container) con i prerequisiti di [build.md](build.md)
- [ ] Costruzione dell'ISO:
  ```bash
  cd distro && sudo ./build.sh
  ```
- [ ] ISO generata: `distro/AuraOS-1.0-amd64.iso`
- [ ] Test di avvio dell'ISO in macchina virtuale (BIOS e UEFI)
- [ ] Test di avvio su hardware reale (PC datato, MacBook late 2008)
- [ ] Calcolo del checksum:
  ```bash
  sha256sum distro/AuraOS-1.0-amd64.iso > distro/AuraOS-1.0-amd64.iso.sha256
  ```

## Creazione della Release

- [ ] Creare un tag git (es. `v1.0`):
  ```bash
  git tag -a v1.0 -m "AuraOS 1.0 (amd64)"
  git push origin v1.0
  ```
- [ ] Creare una Release su GitHub collegata al tag
- [ ] Caricare come allegati:
  - [ ] `AuraOS-1.0-amd64.iso`
  - [ ] `AuraOS-1.0-amd64.iso.sha256`
- [ ] Aggiungere un changelog nella descrizione della Release

## Metadati del repository

- [ ] Aggiungere la Description: "AuraOS — Lightweight Linux Distribution for Old PCs"
- [ ] Aggiungere i Topics: `linux-distribution`, `debian`, `lxqt`, `calamares`, `lightweight`, `old-computers`, `macbook`
- [ ] Abilitare Issues e Discussions
- [ ] (Opzionale) Abilitare GitHub Actions per la validazione automatica

## Note per la community

- Sottolineare che AuraOS è una distro leggera basata su Debian, pensata per PC datati
- Indicare i requisiti minimi (x86_64, 2 GB di RAM) e l'hardware testato
- Segnalare i parametri di avvio disponibili (Safe Mode / Text Mode) per l'hardware problematico
- Invitare contributi via Pull Request
