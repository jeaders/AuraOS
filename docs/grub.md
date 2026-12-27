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
2. Prepara la directory di staging: menu `/boot/grub/grub.cfg`, tema, font e moduli GRUB
3. Genera l'**ISO ibrida BIOS + UEFI** con `grub-mkrescue`, che crea automaticamente l'immagine di boot BIOS (El Torito), la **EFI System Partition in FAT** (con `EFI/BOOT/BOOTX64.EFI`) e l'MBR/GPT ibrido per l'avvio da USB

`grub-mkrescue` sostituisce `grub-mkstandalone`: quest'ultimo produce un'immagine binaria PE, **non** un filesystem FAT, quindi l'ESP risultava non avviabile dai Mac UEFI-only. A `grub-mkrescue` non vengono passate opzioni extra: ogni argomento non-opzione viene interpretato come directory sorgente.

## Note

- Sul **sistema installato**, GRUB è configurato da Calamares/`grub-install`
- L'avvio automatico e il timeout sono definiti nel `grub.cfg`
- Se la grafica non parte (soprattutto su Mac e GPU vecchie), usa **Safe Mode**
