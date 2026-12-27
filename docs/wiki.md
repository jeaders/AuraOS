# AuraOS Wiki

Benvenuto nella wiki di AuraOS! Qui trovi guide dettagliate e documentazione tecnica.

## Guide Utente

- [Guida Utente](user-guide.md) - Guida introduttiva per nuovi utenti
- [Installazione](installation.md) - Come installare AuraOS
- [Configurazione](configuration.md) - Personalizzare AuraOS
- [Risoluzione Problemi](troubleshooting.md) - Problemi comuni e soluzioni

## Guide Sviluppatore

- [Build da Sorgente](build.md) - Come buildare l'ISO di AuraOS
- [Kernel](kernel.md) - Il kernel usato da AuraOS
- [GRUB](grub.md) - Configurazione del bootloader
- [Filesystem](filesystem.md) - Struttura del filesystem
- [Contributi](https://github.com/jeaders/AuraOS/blob/main/CONTRIBUTING.md)

## Architettura

```
+------------------+
|   GRUB 2         |  (ISO ibrida BIOS + UEFI)
+------------------+
         |
+------------------+
|   Linux Kernel   |  (kernel Debian 6.x, amd64)
+------------------+
         |
+------------------+
|   Initramfs      |  (live-boot + live-config)
+------------------+
         |
+------------------+
|   Root FS        |  (Debian 13 "trixie" + squashfs nel live)
+------------------+
         |
+------------------+
|   systemd        |
+------------------+
         |
+------------------+
|   LightDM        |  (autologin)
+------------------+
         |
+------------------+
|   LXQt Desktop   |  (ambiente desktop leggero)
+------------------+
```

## FAQ

**Q: AuraOS è basata su quale distribuzione?**
A: AuraOS è basata su **Debian 13 "trixie"** (64-bit), una base stabile e sicura.

**Q: Posso installare AuraOS sul mio computer?**
A: Sì. Serve una CPU **a 64-bit** (Debian 13 non supporta più i 32-bit). L'installazione avviene con **Calamares**.

**Q: Qual è l'ambiente desktop?**
A: **LXQt**, un desktop leggero e veloce, adatto anche a PC con poca RAM.

**Q: Il "desktop web" in HTML/CSS/JS fa parte della distro?**
A: No. AuraOS Web Desktop è un **progetto separato** (un OS virtuale nel browser), non incluso nella distro. Vedi il README principale.

**Q: Posso contribuire al progetto?**
A: Assolutamente sì! Leggi [CONTRIBUTING.md](https://github.com/jeaders/AuraOS/blob/main/CONTRIBUTING.md) per iniziare.

**Q: AuraOS è gratuita?**
A: Sì, AuraOS è completamente gratuita e open source, rilasciata sotto licenza MIT.

**Q: Quali sono i requisiti minimi?**
A: CPU x86_64 (64-bit), 2 GB RAM, 16 GB disco. Consigliati: 4 GB RAM e SSD 32 GB+.

## Links Utili

- [Repository GitHub](https://github.com/jeaders/AuraOS)
- [Download Releases](https://github.com/jeaders/AuraOS/releases)
- [Segnala un Bug](https://github.com/jeaders/AuraOS/issues)
- [Discussioni](https://github.com/jeaders/AuraOS/discussions)
