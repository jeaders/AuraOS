# Filesystem di AuraOS

AuraOS usa un **normale filesystem Linux gerarchico**, come ogni sistema Debian. Non c'è un filesystem proprietario né una cartella speciale per un desktop web: il sistema è un Debian standard con LXQt.

## Come è costruito

- Il root filesystem viene creato con `debootstrap --variant=minbase` da Debian 13 "trixie"
- La configurazione AuraOS si trova in [`distro/debian/`](../distro/debian/) e viene copiata sopra al rootfs durante la build
- Nel **live** il rootfs è impacchettato in un `filesystem.squashfs` (sola lettura); le modifiche vivono in un overlay temporaneo in RAM
- Dopo l'installazione con Calamares, il sistema è un normale Debian su disco

## Struttura (sistema installato)

```
/
├── bin/  sbin/  lib/  lib64/   # Binari e librerie di sistema
├── usr/                        # Programmi utente
│   ├── bin/  sbin/
│   └── share/
│       ├── applications/       # Launcher (incluso "Installa AuraOS")
│       └── auraos/packages/    # Elenco pacchetti (base.list)
├── etc/                        # Configurazioni
│   ├── lightdm/                # Display manager (sessione LXQt)
│   ├── apt/                    # Sorgenti APT (Debian trixie)
│   ├── NetworkManager/         # Rete (WiFi/Ethernet)
│   ├── sudoers.d/              # Regola NOPASSWD per Calamares
│   └── skel/                   # Home di default per i nuovi utenti
├── home/auraos/                # Home utente
├── boot/                       # Kernel e GRUB
├── var/  run/  tmp/  proc/  sys/  dev/
└── ...
```

## Partizioni (installazione)

- **/** — root filesystem (ext4)
- **/boot** — file di avvio (opzionale, 512 MB)
- **/home** — dati utente (opzionale, separato)
- **swap** — memoria di scambio (opzionale; utile sui PC a bassa RAM)

## Filesystem supportati

- **ext4** — predefinito, affidabile
- **FAT32** — compatibilità con Windows / EFI
- **NTFS** — lettura/scrittura Windows
- **ISO9660 / squashfs** — il supporto live
- **TMPFS** — filesystem in memoria (`/tmp`, `/run`)

## Note

- Il sistema installato occupa molto poco: LXQt è un desktop leggero
- Le applicazioni si installano normalmente via `apt`
- La lista dei pacchetti preinstallati è in [`distro/packages/base.list`](../distro/packages/base.list)
