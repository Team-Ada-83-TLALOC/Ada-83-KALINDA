* Structure du système

| package | spécif | corps | 
| TYPES | [types.ads] (/src/api/types.ads) | [types.adb] (https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/types.adb) |
| MEMORY | [memory.ads](https://framagit.org/VMo/kalinda/-/blob/main/src/api/memory.ads) | [memory.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/memory.adb) |
| KALINDA | [kalinda.ads](https://framagit.org/VMo/kalinda/-/blob/main/src/api/kalinda.ads) | [kalinda.adb](https://framagit.org/VMo/kalinda/-/blob/main/src/api_bdy/kalinda.adb) |

Le package KALINDA contient les spécifications de sous-packages : 

NOYAU ; DEVICES ; DRAW ; FONTS ; EVENTS ; TOOL_UTILS ; WINDOWS ; CONTROLS ; MENUS ; TEXT_EDIT ; DIALOGS ; FILES ; RESOURCES ; DISK_INIT

 * Implémentations

Dont les corps contenant les appels via tables et les implémentations sont :


| NOYAU | | | kalinda-noyau.adb | kalinda-noyau-impl.adb |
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