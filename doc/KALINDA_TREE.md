```
.
├── build_rpi1Bplus_nu
│           les .ali .o tentative arm
│   └── systeme.o
├── build_x86_64_linux
│           les .ali .o de gnat ...
├── doc
│   ├── KALINDA_STRUCTURE.md
│   └── KALINDA_TREE.md
├── FA
├── gnat_kalinda.gce
├── go
├── ide_x86_64_linux
├── kalinda.gpj
├── KALINDA_TREE.md
├── make_ide_x86_64_linux_fb.sh
├── make_x86_64_linux_fb.sh
├── README.md
├── scripts
│   ├── make_rpi1Bplus_nu.sh
│   ├── make_rv32_nu.sh
│   ├── make_test.sh
│   ├── prnc.sh
│   └── prns.sh

// C'est ici que c'est important

├── src
│   ├── api
│   │   ├── io_exceptions.ads
│   │   ├── kalinda.ads
│   │   ├── memory.ads
│   │   └── types.ads
│   ├── api_bdy
│   │   ├── kalinda.adb
│   │   ├── kalinda-controls.adb
│   │   ├── kalinda-devices.adb
│   │   ├── kalinda-dialogs.adb
│   │   ├── kalinda-disk_init.adb
│   │   ├── kalinda-draw.adb
│   │   ├── kalinda-events.adb
│   │   ├── kalinda-files.adb
│   │   ├── kalinda-fonts.adb
│   │   ├── kalinda-menus.adb
│   │   ├── kalinda-noyau.adb
│   │   ├── kalinda-resources.adb
│   │   ├── kalinda-standard_file.adb
│   │   ├── kalinda-text_edit.adb
│   │   ├── kalinda-tool_utils.adb
│   │   ├── kalinda-windows.adb
│   │   ├── memory.adb
│   │   └── types.adb
│   ├── finder
│   │   ├── finder_code.adb
│   │   ├── finder_code.ads
│   │   ├── finder_code-cleanup_cmds.adb
│   │   ├── finder_code-copy.adb
│   │   ├── finder_code-deskmenus.adb
│   │   ├── finder_code-edit_cmds.adb
│   │   ├── finder_code-icons.adb
│   │   ├── finder_code-lists.adb
│   │   ├── finder_code-moves.adb
│   │   └── finder_code-scrollers.adb
│   ├── hide
│   │   ├── asm_code.ads
│   │   ├── dispatch.ads
│   │   ├── floppy_drvr.ads
│   │   ├── globales.ads
│   │   ├── keyboard_drvr.ads
│   │   ├── mouse_drvr.ads
│   │   ├── video_drvr.adb
│   │   └── video_drvr.ads
│   ├── ide
│   │   ├── ide_code.adb
│   │   ├── ide_code.ads
│   │   └── ide_code-ide_menus.adb
│   ├── ide.adb
│   ├── impl_sys
│   │   ├── kalinda-controls-impl.adb
│   │   ├── kalinda-devices-impl.adb
│   │   ├── kalinda-dialogs-impl.adb
│   │   ├── kalinda-disk_init-impl.adb
│   │   ├── kalinda-draw-impl.adb
│   │   ├── kalinda-draw-impl-draw_rgns.adb
│   │   ├── kalinda-draw-impl-std_procs.adb
│   │   ├── kalinda-events-impl.adb
│   │   ├── kalinda-files-impl.adb
│   │   ├── kalinda-files-impl-btrees.adb
│   │   ├── kalinda-files-impl-caches.adb
│   │   ├── kalinda-files-impl-sync.adb
│   │   ├── kalinda-fonts-impl.adb
│   │   ├── kalinda-menus-impl.adb
│   │   ├── kalinda-noyau-impl.adb
│   │   ├── kalinda-resources-impl.adb
│   │   ├── kalinda-standard_file-impl.adb
│   │   ├── kalinda-text_edit-impl.adb
│   │   ├── kalinda-tool_utils-impl.adb
│   │   ├── kalinda-windows-impl.adb
│   │   └── memory-impl.adb
│   ├── rpi1Bplus_nu
│   │   ├── frame_buffer.adb
│   │   ├── frame_buffer.ads
│   │   ├── kernel.adb
│   │   ├── mbox.adb
│   │   ├── mbox.ads
│   │   ├── uart0.adb
│   │   └── uart0.ads
│   ├── systeme.adb
│   ├── systeme.ads
│   ├── test_kalinda.adb
│   ├── x86_32_nu
│   │   ├── calendar.adb
│   │   └── calendar.ads
│   └── x86_64_linux
│       ├── asm_code.adb
│       ├── dependances_machine.ads
│       ├── floppy_drvr.adb
│       ├── keyboard_drvr.adb
│       ├── mouse_drvr.adb
│       └── video_drvr-frame_buffer.adb
├── src_pdf
|              pour impression pas important
├── systeme_x86_64_linux
└── tests_rpi1Bplus_nu

17 directories, 403 files
```