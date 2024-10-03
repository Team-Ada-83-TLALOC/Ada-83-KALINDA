 # Kalinda OS (Ada 83)

This is a Mac plus like operating system written in Ada 83 language.
* Entry point SYSTEM 
[systeme.ads](https://framagit.org/VMo/kalinda/-/blob/main/src/systeme.ads)
[systeme.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/systeme.adb)

* Interfaces


| package | spécification | corps |
| ------ | ------ | ------
| TYPES  | [types.ads](https://framagit.org/VMo/kalinda/-/blob/main/src/api/types.ads)       | [types.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/types.adb) 
| MEMORY  | [memory.ads](https://framagit.org/VMo/kalinda/-/blob/main/src/api/memory.ads)       | [memory.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/memory.adb) 
| KALINDA  | [kalinda.ads](https://framagit.org/VMo/kalinda/-/blob/main/src/api/kalinda.ads)       | [kalinda.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda.adb) 


KALINDA package contains specifications of OS API sub-packages:


| sub-package | body | implementation |
| ------ | ------ | ---
| NOYAU | [kalinda-noyau.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-noyau.adb) | [kalinda-noyau-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-noyau-impl.adb)|
| DEVICES | [kalinda-devices.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda-devices.adb) | [kalinda-devices-impl.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/impl_sys/kalinda-devices-impl.adb)|



 

| DEVICES | | | kalinda-devices.adb | kalinda-devices-impl.adb |
| DRAW | | | kalinda-draw.adb | kalinda-draw-impl.adb |
| FONTS | | | kalinda-fonts.adb | kalinda-fonts-impl.adb |
| EVENTS | | | kalinda-events.adb | kalinda-events-impl.adb |
| | | | kalinda-fonts.adb | kalinda-fonts-impl.adb |
| TOOL_UTILS | | | kalinda-tool_utils.adb | kalinda-tool_utils-impl.adb |
| WINDOWS | | | kalinda-windows.adb | kalinda-windows-impl.adb |
| CONTROLS | | | kalinda-controls.adb | kalinda-controls-impl.adb |
| MENUS | | | kalinda-menus.adb | kalinda-menus-impl.adb |
| TEXT_EDIT | | | kalinda-text_edit.adb | kalinda-text_edit-impl.adb |
| DIALOGS | | | kalinda-dialogs.adb | kalinda-dialogs-impl.adb |
| FILES | | | kalinda-files.adb | kalinda-files-impl.adb |
| RESOURCES | | | kalinda-resources.adb | kalinda-resources-impl.adb |
| DISK_INIT | | | kalinda-disk_init.adb | kalinda-disk_init-impl.adb |