 # Kalinda OS (Ada 83)

KALINDA is an operating system written in Ada 83, inspired by the Macintosh Plus system and by the
*Inside Macintosh* books (volumes I to IV), whose programming interfaces it reimplements from scratch.
It contains no Apple code, ROM or system file.

**Trademarks.** Apple, the Apple logo, Macintosh and Finder are trademarks of Apple Inc., registered in the
U.S. and other countries. KALINDA is an independent project: it is not affiliated with, sponsored or endorsed
by Apple Inc. These names are only used here to describe what KALINDA is inspired by. The desktop program of
KALINDA is called *Bureau* and its system menu carries a feather, KALINDA's own symbol.

**Graphic resources.** The bitmaps of the ROM resources (icons, cursors, patterns and the three system fonts,
in `src/impl_sys/kalinda-resources-impl.adb`) were copied by hand from the original Macintosh ones a long time
ago. They are to be redrawn before any public release; the inventory is in lot 3F
(`KALINDA_LOT_3F.md`).

## Build and run (Linux, X11)

Packages: `gnat` (compiled with `-gnat83`), `libx11-dev`, `xz-utils`.

```sh
./make_x86_64_linux_X11.sh           # builds ./systeme_x86_64_X11 (objects in build_x86_64_X11/)
xz -dk FA.xz                         # once: working floppy volume FA from its compressed reference
./systeme_x86_64_X11                 # then type   I FA   at the "DISK (I(nsert) nom >" prompt
```

The X11 window shows the Kalinda screen; the shell window keeps the prompt, traces and `gdb`.

Headless test bench (packages `xvfb xdotool imagemagick`): `scripts/essai_x11.sh [bureau|menus|ouvrir|double_clic|fenetre|dossier|renommer|volume|position|retaille|defilement|icones|edition|depots|dupliquer|deux_volumes|infos|ranger|copie_fb|clignotement|initialiser|illisible|bureau_pose|remplacer|corbeille|arret]`,
screenshots and traces go to `essais/`.
File system test without the Finder (catalogue B-tree, deletion, file growth, two sessions on one volume): `scripts/essai_catalogue.sh`.

See also [doc/KALINDA_STRUCTURE.md](doc/KALINDA_STRUCTURE.md) (dispatch mechanism) and
[doc/KALINDA_TREE.md](doc/KALINDA_TREE.md) (source tree).
## Entry point procedure SYSTEM 
[systeme.ads](src/systeme.ads) ;
[systeme.adb](src/systeme.adb)

## Interfaces


| package | spécification | corps |
| ------ | ------ | ------
| TYPES  | [types.ads](src/api/types.ads)       | [types.adb](src/api_bdy/types.adb) 
| MEMORY  | [memory.ads](src/api/memory.ads)       | [memory.adb](src/api_bdy/memory.adb) 
| KALINDA  | [kalinda.ads](src/api/kalinda.ads)       | [kalinda.adb](src/api_bdy/kalinda.adb) 


KALINDA package contains specifications of OS API sub-packages whose bodies are mainly launchers of implementation subprograms:


| sub-package | separate body | subunit implementation |
| ------ | ------ | ---
| NOYAU | [kalinda-noyau.adb](src/api_bdy/kalinda-noyau.adb) | [kalinda-noyau-impl.adb](src/impl_sys/kalinda-noyau-impl.adb)|
| DEVICES | [kalinda-devices.adb](src/api_bdy/kalinda-devices.adb) | [kalinda-devices-impl.adb](src/impl_sys/kalinda-devices-impl.adb)|
| DRAW | [kalinda-draw.adb](src/api_bdy/kalinda-draw.adb) | [kalinda-draw-impl.adb](src/impl_sys/kalinda-draw-impl.adb)|
| FONTS | [kalinda-fonts.adb](src/api_bdy/kalinda-fonts.adb) | [kalinda-fonts-impl.adb](src/impl_sys/kalinda-fonts-impl.adb)|
| EVENTS | [kalinda-events.adb](src/api_bdy/kalinda-events.adb) | [kalinda-events-impl.adb](src/impl_sys/kalinda-events-impl.adb)|
| TOOL_UTILS | [kalinda-tool_utils.adb](src/api_bdy/kalinda-tool_utils.adb) | [kalinda-tool_utils-impl.adb](src/impl_sys/kalinda-tool_utils-impl.adb)|
| WINDOWS | [kalinda-windows.adb](src/api_bdy/kalinda-windows.adb) | [kalinda-windows-impl.adb](src/impl_sys/kalinda-windows-impl.adb)|
| CONTROLS | [kalinda-controls.adb](src/api_bdy/kalinda-controls.adb) | [kalinda-controls-impl.adb](src/impl_sys/kalinda-controls-impl.adb)|
| MENUS | [kalinda-menus.adb](src/api_bdy/kalinda-menus.adb) | [kalinda-menus-impl.adb](src/impl_sys/kalinda-menus-impl.adb)|
| TEXT_EDIT | [kalinda-text_edit.adb](src/api_bdy/kalinda-text_edit.adb) | [kalinda-text_edit-impl.adb](src/impl_sys/kalinda-text_edit-impl.adb)|
| DIALOGS | [kalinda-dialogs.adb](src/api_bdy/kalinda-dialogs.adb) | [kalinda-dialogs-impl.adb](src/impl_sys/kalinda-dialogs-impl.adb)|
| FILES | [kalinda-files.adb](src/api_bdy/kalinda-files.adb) | [kalinda-files-impl.adb](src/impl_sys/kalinda-files-impl.adb)|
| RESOURCES | [kalinda-resources.adb](src/api_bdy/kalinda-resources.adb) | [kalinda-resources-impl.adb](src/impl_sys/kalinda-resources-impl.adb)|
| DISK_INIT | [kalinda-disk_init.adb](src/api_bdy/kalinda-disk_init.adb) | [kalinda-disk_init-impl.adb](src/impl_sys/kalinda-disk_init-impl.adb)|

## Desktop program (Bureau)

The desk management program, *Bureau* (the sources keep the historical package name FINDER_CODE), is the first user visible part of the system. Its code is launched by SYSTEME through NOYAU.GO and its sources are :


| package | spécification | corps |
| ------ | ------ | ------
| FINDER_CODE  | [finder_code.ads](src/finder/finder_code.ads)       | [finder_code.adb](src/finder/finder_code.adb)

| sub package | separate body |
| ------ | ------ |
| DESK_MENUS  | [finder_code-deskmenus.adb](src/finder/finder_code-deskmenus.adb)
| ICONS  | [finder_code-icons.adb](src/finder/finder_code-icons.adb)
| LISTS  | [finder_code-lists.adb](src/finder/finder_code-lists.adb)
| EDIT_CMDS  | [finder_code-edit_cmds.adb](src/finder/finder_code-edit_cmds.adb)
| MOVES  |  [finder_code-moves.adb](src/finder/finder_code-moves.adb)
| CLEANUP_CMDS  |  [finder_code-cleanup_cmds.adb](src/finder/finder_code-cleanup_cmds.adb)
| COPY  | [finder_code-copy.adb](src/finder/finder_code-copy.adb)
| SCROLLERS  | [finder_code-scrollers.adb](src/finder/finder_code-scrollers.adb)