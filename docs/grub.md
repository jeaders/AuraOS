# GRUB Bootloader

AuraOS utilizza **GRUB 2** come bootloader. Il file di configurazione della ISO è in [`distro/boot/grub/grub.cfg`](../distro/boot/grub/grub.cfg).

## Panoramica

- Supporto **BIOS** e **UEFI** (ISO ibrida)
- Menu con voci Normale / Safe Mode / Text Mode
- Configurazione essenziale (senza tema grafico), più affidabile sull'hardware datato
- Kernel e initramfs caricati da `/live/`

## Configurazione

### grub.cfg

Voci principali:

1. **AuraOS** — avvio normale con interfaccia grafica (LXQt)
2. **AuraOS (Safe Mode)** — avvio con `nomodeset`, per GPU/Mac problematici
3. **AuraOS (Text Mode)** — avvio in modalità testo, per il troubleshooting

Le entry usano le opzioni live di Debian:

```
linux /live/vmlinuz boot=live quiet splash live-media-path=/live
initrd /live/initrd.img
```

## Come nasce l'ISO

La creazione dell'avvio è gestita da `distro/build.sh`, che:

1. Copia kernel (`vmlinuz`) e initramfs (`initrd.img`) in `/live/`
2. Crea i binari di avvio con `grub-mkstandalone` per **i386-pc** (BIOS) e **x86_64-efi** (UEFI)
3. Genera l'ISO con `xorriso` (`-eltorito-boot` per BIOS, `-eltorito-alt-boot` per UEFI)
4. Rende l'ISO ibrida con le opzioni native GRUB di `xorriso`: `--grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img`, `--grub2-boot-info` e `-efi-boot-part --efi-boot-image` (come `grub-mkrescue`; il vecchio tool esterno `isohybrid` non è compatibile con un'ISO basata su GRUB)

## Note

- Sul **sistema installato**, GRUB è configurato da Calamares/`grub-install`
- L'avvio automatico e il timeout sono definiti nel `grub.cfg`
- Se la grafica non parte (soprattutto su Mac e GPU vecchie), usa **Safe Mode**
