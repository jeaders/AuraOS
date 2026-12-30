# Checklist per il rilascio su GitHub

Checklist per pubblicare una release di **AuraOS** (la distribuzione Linux).

## Configurazione una-tantum (chiave e repository)

La prima volta è necessario preparare la **chiave di firma** e il **repository APT**.

- [ ] Generare la chiave di firma AuraOS:
  ```bash
  make gpg-key          # oppure: tools/auraos-gpg-setup.sh
  ```
  Lo script crea la chiave in `~/.auraos-gnupg`, esporta la **chiave pubblica**
  in `distro/packaging/auraos-archive-keyring/auraos-archive-keyring.pub`
  (va committata) e la **chiave privata** in `/tmp/auraos-gpg-private.key`.
- [ ] Aggiungere i tre secret di repository (Settings → Secrets and variables → Actions):
  - `AURAOS_GPG_PRIVATE_KEY` = contenuto completo del file della chiave privata
  - `AURAOS_GPG_KEY` = `archive@auraos.local`
  - `AURAOS_GPG_PASSPHRASE` = la passphrase della chiave di firma

  > La chiave è protetta da passphrase e la CI non ha un terminale: `build.sh` e
  > `build-apt-repo.sh` la forniscono a `gpg` via file-descriptor con
  > `--pinentry-mode loopback`, così la firma di ISO e repository avviene senza
  > pinentry. Se questo secret manca o è sbagliato, la firma fallisce
  > (`No passphrase given`) e la release resta senza `.asc`/`InRelease`.
  > Se la chiave non avesse passphrase, basterebbero i due secret precedenti.
- [ ] Committare la chiave pubblica e cancellare quella privata:
  ```bash
  git add distro/packaging/auraos-archive-keyring/auraos-archive-keyring.pub
  git commit -m "add AuraOS archive signing key"
  shred -u /tmp/auraos-gpg-private.key
  ```
- [ ] Abilitare **GitHub Pages** (Settings → Pages): *Source* = **Deploy from a
  branch**, *Branch* = **gh-pages** / **/(root)**. La CI pubblicherà il
  repository dei pacchetti in `https://jeaders.github.io/AuraOS/apt`.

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
- [ ] Calcolo del checksum (già fatto da `build.sh`):
  ```bash
  sha256sum distro/AuraOS-1.0-amd64.iso > distro/AuraOS-1.0-amd64.iso.sha256
  ```

## Creazione della Release

La pubblicazione è **automatica**: un tag `v*` fa partire la CI che ricostruisce
l'ISO, la firma, la verifica, pubblica il repository APT su GitHub Pages e crea
la GitHub Release con ISO + checksum + firma + note.

- [ ] Creare e pushare un tag (es. `v1.0`):
  ```bash
  make release TAG=v1.0
  # oppure a mano:
  git tag -a v1.0 -m "AuraOS 1.0 (amd64)"
  git push origin v1.0
  ```
- [ ] Atteso il job **`release`** in Actions (dopo `validate` → `build-iso`; il
  job `apt-repo` pubblica i pacchetti su GitHub Pages)
- [ ] Verificato che la Release contenga:
  - [ ] `AuraOS-1.0-amd64.iso`
  - [ ] `AuraOS-1.0-amd64.iso.sha256`
  - [ ] `AuraOS-1.0-amd64.iso.asc` (firma GPG, se i secret sono configurati)
- [ ] Verificato che `https://jeaders.github.io/AuraOS/apt/dists/trixie/InRelease` sia raggiungibile
- [ ] Le note della Release derivano da [`RELEASE_NOTES.md`](../RELEASE_NOTES.md)

> Se serve pubblicare a mano: scarica l'artifact `AuraOS-1.0-amd64` dall'ultima
> run verde e allega ISO + `.sha256` (+ `.asc`) a una Release collegata al tag.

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
