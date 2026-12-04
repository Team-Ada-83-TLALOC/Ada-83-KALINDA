# KALINDA — Arborescence des sources

Mise à jour du 2 décembre 2026 (lot 0), revue au lot 4c. Seule la cible **x86_64 Linux X11** est développée ; les autres cibles sont gelées mais conservées « en prévision de » (portabilité par les interfaces simples des pilotes).

```
.
├── README.md
├── FA.xz                           volume disquette de référence, compressé (FA décompressé est ignoré par git)
├── make_x86_64_linux_X11.sh        CIBLE ACTIVE : construit ./systeme_x86_64_X11 dans build_x86_64_X11/
├── make_x86_64_linux_fb.sh         gelée : framebuffer Linux, construit ./systeme_x86_64_linux_fb
├── make_ide_x86_64_linux_fb.sh     gelée : programme IDE
├── make_appli_x86_64_X11.sh        une application : src/appli/NOM.adb -> appli_x86_64_X11/libNOM.so
├── kalinda.gpj  gnat_kalinda.gce  .kateproject  .gdbinit      réglages d'éditeurs et de gdb
├── doc
│   ├── KALINDA_APPLICATIONS.md     écrire, construire et poser une application, poser des documents
│   ├── KALINDA_STRUCTURE.md        mécanisme de relance par TOC (DISPATCH)
│   └── KALINDA_TREE.md             ce fichier
├── scripts
│   ├── essai_x11.sh                banc d'essai sans écran (Xvfb + xdotool), sorties dans essais/
│   ├── essai_catalogue.sh          banc du catalogue (FILES) sans Bureau
│   ├── menage_essais.sh            ne garde que la dernière sortie de chaque scénario dans essais/
│   ├── pose_appli.sh               pose une application (ou un document) sur un volume
│   ├── pose_document.sh            pose un document texte (pose_appli.sh --document)
│   ├── inventaire_commentaires.py  recensement du code mis en commentaire
│   ├── make_rpi1Bplus_nu.sh        gelée : Raspberry Pi 1B+ nu
│   ├── make_rv32_nu.sh             gelée : RISC-V 32 nu
│   └── prnc.sh  prns.sh            impression enscript des sources
├── archives                        pièces retirées du service, gardées pour mémoire (lot 4c) :
│                                   test_kalinda.adb et make_test.sh (cible src/linux_dep disparue),
│                                   repare_volume_lot0.py (réparation de FA.xz faite au lot 4a)
├── src_pdf                         impressions des sources (non essentiel)
└── src
    ├── systeme.ads  systeme.adb    procédure principale SYSTEME
    ├── ide.adb                     programme annexe (gelé)
    │
    ├── api                         INTERFACES PUBLIQUES
    │   ├── types.ads               types de base
    │   ├── memory.ads              Memory Manager (hors KALINDA, à dessein)
    │   ├── kalinda.ads             tous les autres gestionnaires en sous-paquetages
    │   └── io_exceptions.ads
    ├── api_bdy                     CORPS DE RELANCE (appels via DISPATCH.ADRS_TOC)
    │   ├── types.adb  memory.adb  kalinda.adb
    │   └── kalinda-<gestionnaire>.adb      un par sous-paquetage : noyau, devices, draw, fonts, events,
    │                                       tool_utils, windows, controls, menus, text_edit, dialogs,
    │                                       files, resources, disk_init, standard_file
    ├── impl_sys                    CODE SYSTEME UNIVERSEL (multi-machines), un IMPL par gestionnaire
    │   ├── memory-impl.adb
    │   ├── kalinda-<gestionnaire>-impl.adb
    │   ├── kalinda-draw-impl-draw_rgns.adb  kalinda-draw-impl-std_procs.adb
    │   └── kalinda-files-impl-btrees.adb  -caches.adb  -sync.adb
    ├── hide                        PIECES PROCHES DU MATERIEL, INTERFACES COMMUNES AUX CIBLES
    │   ├── dispatch.ads            table des TOC
    │   ├── globales.ads            globales système et globales par tâche
    │   ├── asm_code.ads            interface processeur (corps par cible)
    │   ├── video_drvr.ads/.adb     pilote vidéo commun ; le séparé FRAME_BUFFER est fourni par la cible
    │   └── floppy_drvr.ads  keyboard_drvr.ads  mouse_drvr.ads      interfaces des pilotes (corps par cible)
    ├── finder                      LE BUREAU (EX-FINDER), seule application faisant partie du système
    │   ├── finder_code.ads/.adb
    │   ├── finder_code-<sous_paquetage>.adb    deskmenus, icons, lists, edit_cmds, moves,
    │   │                                       cleanup_cmds, scrollers
    │   └── copie_fichiers.ads/.adb copie en profondeur (données et ressources #NOM)
    ├── impl_appl                   CORPS VIDES DES IMPL POUR LES APPLICATIONS, ET LEUR dispatch.ads
    │                               (BASE_TOC ECRITE PAR LE CHARGEUR) ; JAMAIS DANS LE SYSTEME
    ├── appli                       LES APPLICATIONS : bonjour.adb (démonstration), compteur.ads
    ├── essais                      PROGRAMMES DE BANC : essai_catalogue.adb, pose_appli.adb
    │
    ├── x86_64_linux                COMMUN AUX CIBLES LINUX (X11 ET FB)
    │   ├── asm_code.adb            ASM GNAT (MACHINE_CODE) : commutation, RFLAGS ; E/S de ports vides
    │   ├── dependances_machine.ads RAM simulée (16 Mo)
    │   ├── chargeur_hote.ads/.adb  chargement d'une application de l'hôte (dlopen, dlclose)
    │   └── floppy_drvr.adb         disquette = fichier hôte via DIRECT_IO, invite « DISK » dans le shell
    ├── x86_64_X11                  CIBLE ACTIVE
    │   ├── kalinda_x11.c           fenêtre « KALINDA - ecran » et événements Xlib
    │   ├── video_drvr-frame_buffer.adb     plan 1 bit en mémoire, présentation X11 (OP_OK_REFRESH)
    │   ├── x11_input.ads/.adb      tâche LISTEN : souris, clavier, fermeture
    │   └── keyboard_drvr.adb  mouse_drvr.adb
    ├── x86_64_linux_fb             gelée : framebuffer /dev/fb0 et souris /dev/input
    ├── x86_32_nu                   gelée : PC x86 nu (CALENDAR)
    ├── rpi1Bplus_nu                gelée : Raspberry Pi 1B+ nu (kernel, mbox, uart0, frame_buffer)
    └── ide                         gelée : programme IDE
```

## Ordre de recherche des sources (cible X11)

`gnatmake` cherche les unités dans l'ordre des `-aI` de `make_x86_64_linux_X11.sh` :
`src`, `api`, `api_bdy`, `finder`, `impl_sys`, `hide`, `x86_64_linux`, `x86_64_X11`. Les applications prennent `impl_appl` à la place de `impl_sys` (`make_appli_x86_64_X11.sh`).

**Une unité ne doit exister qu'en un seul exemplaire sur ce chemin.** Sinon, c'est le premier trouvé qui est compilé, et l'autre devient du code mort qui diverge. C'est ce qui était arrivé à `x86_64_X11/video_drvr.adb`, supprimé au lot 0.

## Particularismes GNAT (relevé du lot 0, mis à jour au lot 1)

Ce sont les écarts à l'Ada 83 strict, à confiner dans les répertoires de cible :

| Construction | Où | Remarque |
|---|---|---|
| `pragma INTERFACE (C, …)` | `x86_64_X11/` (3) | Ada 83 standard depuis le lot 1 ; le nom externe (nom Ada en minuscules : `kx11_open`, …) est une convention GNAT |
| `MACHINE_CODE`, `'ASM_INPUT`, `'ASM_OUTPUT`, `pragma ADA_95` | `x86_64_linux/asm_code.adb` | inévitable, déjà confiné |
| `pragma INTERFACE (ADA, …)` avec `for … use at` sur sous-programme | tous les corps de relance (≈ 520) | cœur du mécanisme de relance : c'est à TLALOC de l'accepter |
| `pragma SHARED` | `x86_64_X11/x11_input.adb` (10) | Ada 83 standard (RM 9.11), mais GNAT le signale comme non standard |
| `TEXT_IO` pour des traces | `files-impl`, `files-impl-sync`, `memory-impl`, `events-impl`, `types.adb`, `finder_code.adb` | traces de mise au point dans du code universel, à regrouper derrière un paquetage de trace dépendant de la cible |
