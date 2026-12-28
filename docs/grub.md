# GRUB Bootloader

AuraOS utilizza **GRUB 2** come bootloader. Il file di configurazione della ISO è in [`distro/boot/grub/grub.cfg`](../distro/boot/grub/grub.cfg).

## Panoramica

- Supporto **BIOS** e **UEFI** (ISO ibrida)
- Menu con voci Normale / Safe Mode / Text Mode
- Menu **grafico con tema e font grande** (`distro/branding/grub/`); se il font o
  il terminale grafico non sono disponibili, GRUB ripiega automaticamente sul
  testo puro, così il menu resta sempre leggibile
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
2. Prepara la directory di staging: menu `/boot/grub/grub.cfg`, tema
   (`theme.txt` + sfondo), font del menu e moduli GRUB
3. Genera il font grande del menu (`boot/grub/fonts/auraos.pf2`) da un TrueType
   con `grub-mkfont` (pacchetto `grub-common`); se non è possibile, il menu usa
   il font Unifont incluso
4. Costruisce i core GRUB con `grub-mkimage`, usando il **GRUB della rootfs
   (Debian trixie, GRUB 2.12)** e non quello della macchina di build:
   - **BIOS**: `-O i386-pc-eltorito` → `eltorito.img` (avvio BIOS/CD e USB)
   - **UEFI 64-bit**: `-O x86_64-efi` → `BOOTX64.EFI` (tutti i Mac dal late 2008
     e tutti i PC a 64-bit)
   - **UEFI 32-bit** (best-effort): `-O i386-efi` → `BOOTIA32.EFI`
5. Crea a mano la **EFI System Partition** come immagine **FAT16 da 16 MiB**
   (`mkfs.vfat -F 16`) contenente `EFI/BOOT/BOOTX64.EFI`
6. Assembla l'**ISO ibrida BIOS + UEFI** con `xorriso -as mkisofs`, con
   `-b …/eltorito.img` (El Torito BIOS), `-efi-boot …/efi.img -efi-boot-part
   --efi-boot-image` (ESP promossa a partizione EFI GPT) e `--grub2-mbr …/
   boot_hybrid.img` (MBR/GPT ibrido per l'avvio da USB)

> **Perché il GRUB viene preso dalla rootfs e non dall'host?** Il MacBook late
> 2008 è una macchina **EFI 1.10 senza GOP**: può disegnare solo tramite **UGA**.
> GRUB **2.14** ha rimosso il driver UGA (`efi_uga`), quindi un `BOOTX64.EFI`
> costruito con il GRUB dell'host (Ubuntu/GRUB 2.14 in CI) non ha alcun backend
> video su quel Mac → **schermo nero**, mentre i Mac più recenti (con GOP)
> continuano a funzionare. Debian trixie (GRUB **2.12**) include invece
> `efi_uga` per `x86_64-efi` ([Debian bug #1146562](https://bugs.debian.org/1146562)),
> e `base.list` installa `grub-*-bin` nella rootfs. La build prende quindi ogni
> artefatto GRUB dalla rootfs: l'immagine risultante contiene **sia `efi_gop`
> (Mac/PC nuovi) sia `efi_uga` (Mac pre-2009)**, così **una sola ISO** avvia tutti
> i modelli. La build fallisce con un errore esplicito se `efi_uga` non finisce
> nell'immagine, per non rispedire mai più uno schermo nero silenzioso.

> **Perché non `grub-mkrescue`?** `grub-mkrescue` crea la ESP come immagine
> **FAT12** da 2.88 MB. Il firmware dei Mac Intel più vecchi (il MacBook late
> 2008 che vogliamo supportare) non legge una ESP FAT12 e resta su schermo nero,
> mentre la specifica UEFI richiede **FAT16 o FAT32**. AuraOS costruisce quindi
> una ESP FAT16 e assembla l'ISO a mano, eseguendo internamente gli stessi passi
> di `grub-mkrescue` (`grub-mkimage` + `xorriso`).

> **Perché non `grub-mkstandalone`?** Produce un'immagine binaria PE, **non** un
> filesystem FAT: la ESP risultava non avviabile dai Mac UEFI-only.

> **Nota `load_video`**: nei `grub.cfg` scritti a mano non compare mai
> `load_video`. È una funzione shell definita da alcune distribuzioni in
> `/etc/grub.d/00_header`, **non** un comando GRUB: usarla interrompe il menu con
> `error: can't find command 'load_video'`. I driver video si caricano con
> `insmod all_video`.

## Note

- Sul **sistema installato**, GRUB è configurato da Calamares/`grub-install`
- L'avvio automatico e il timeout sono definiti nel `grub.cfg`
- Se la grafica non parte (soprattutto su Mac e GPU vecchie), usa **Safe Mode**
