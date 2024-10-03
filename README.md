 # Kalinda OS (Ada 83)

This is a Mac plus like operating system written in Ada 83 language.
## Entry point procedure SYSTEM 
[systeme.ads](https://framagit.org/VMo/kalinda/-/blob/main/src/systeme.ads) ;
[systeme.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/systeme.adb)

## Interfaces


| package | spécification | corps |
| ------ | ------ | ------
| TYPES  | [types.ads](https://framagit.org/VMo/kalinda/-/blob/main/src/api/types.ads)       | [types.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/types.adb) 
| MEMORY  | [memory.ads](https://framagit.org/VMo/kalinda/-/blob/main/src/api/memory.ads)       | [memory.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/memory.adb) 
| KALINDA  | [kalinda.ads](https://framagit.org/VMo/kalinda/-/blob/main/src/api/kalinda.ads)       | [kalinda.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda.adb) 


KALINDA package contains specifications of OS API sub-packages whose bodies are mainly launchers of implementation subprograms:


| sub-package | separate body | subunit implementation |
| ------ | ------ | ---
| NOYAU | [kalinda-noyau.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-noyau.adb) | [kalinda-noyau-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-noyau-impl.adb)|
| DEVICES | [kalinda-devices.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-devices.adb) | [kalinda-devices-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-devices-impl.adb)|
| DRAW | [kalinda-draw.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-draw.adb) | [kalinda-draw-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-draw-impl.adb)|
| FONTS | [kalinda-fonts.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-fonts.adb) | [kalinda-fonts-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-fonts-impl.adb)|
| EVENTS | [kalinda-events.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-events.adb) | [kalinda-events-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-events-impl.adb)|
| TOOL_UTILS | [kalinda-tool_utils.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-tool_utils.adb) | [kalinda-tool_utils-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-tool_utils-impl.adb)|
| WINDOWS | [kalinda-windows.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-windows.adb) | [kalinda-windows-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-windows-impl.adb)|
| CONTROLS | [kalinda-controls.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-controls.adb) | [kalinda-controls-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-controls-impl.adb)|
| MENUS | [kalinda-menus.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-menus.adb) | [kalinda-menus-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-menus-impl.adb)|
| TEXT_EDIT | [kalinda-text_edit.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-text_edit.adb) | [kalinda-text_edit-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-text_edit-impl.adb)|
| DIALOGS | [kalinda-dialogs.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-dialogs.adb) | [kalinda-dialogs-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-dialogs-impl.adb)|
| FILES | [kalinda-files.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-files.adb) | [kalinda-files-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-files-impl.adb)|
| RESOURCES | [kalinda-resources.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-resources.adb) | [kalinda-resources-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-resources-impl.adb)|
| DISK_INIT | [kalinda-disk_init.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-disk_init.adb) | [kalinda-disk_init-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-disk_init-impl.adb)|

## Finder program

Desk management program is the first user visible part of the system. Its code is launched by SYSTEME through NOYAU.GO and its sources are :


| package | spécification | corps |
| ------ | ------ | ------
| FINDER_CODE  | [finder_code.ads](https://framagit.org/VMo/kalinda/-/blob/main/src/finder/finder_code.ads)       | [finder_code.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/finder/finder_code.adb)

| sub package | separate body |
| ------ | ------ |
| DESK_MENUS  | [finder_code-deskmenus.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/finder/finder_code-deskmenus.adb)
| ICONS  | [finder_code-icons.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/finder/finder_code-icons.adb)
| LISTS  | [finder_code-lists.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/finder/finder_code-lists.adb)
| EDIT_CMDS  | [finder_code-edit_cmds.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/finder/finder_code-edit_cmds.adb)
| MOVES  |  [finder_code-moves.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/finder/finder_code-moves.adb)
| CLEANUP_CMDS  |  [finder_code-cleanup_cmds.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/finder/finder_code-cleanup_cmds.adb)
| COPY  | [finder_code-copy.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/finder/finder_code-copy.adb)
| SCROLLERS  | [finder_code-scrollers.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/finder/finder_code-scrollers.adb)