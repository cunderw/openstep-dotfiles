# X11 applications for Cub'X-Window

These recipes build four X11 applications on OPENSTEP 4.2 (i386) with gcc-4.2 from the
openstep-pkg dev packages. Build in a build VM, not in the user VM.

| App | Version | Toolkit | Recipe | Result |
|---|---|---|---|---|
| LinCity | 1.09 | Xlib | `build-lincity.sh` | Works under Cub'X |
| Xconq | 7.2.2 | Xaw | `build-xconq.sh` | Works under Cub'X |
| XEphem | 3.5.2 | Motif 1.2 | `build-xephem.sh` | Works under Cub'X |
| GIMP | 0.54.1 | Motif 1.2 | `build-gimp.sh` | Works under Cub'X (see "GIMP") |

## Sources

| File | Bytes | sha256 | URL |
|---|---|---|---|
| LinCity-1.09-src.tar.gz | 435795 | 879d5610202c2fa443990601a5b293b87f90acf0425eac6f5c05fb61a077f8c2 | https://discmaster.textfiles.com/file/1625/Skunkware%2098.iso/src/x11/games/LinCity-1.09-src.tar.gz |
| xconq-7.2.2.tar.gz | 1873482 | 6df274ae504469fb5c5f1418f6dc1f66ce66ce4e81dce2e1ebf4316284e9f1cd | https://discmaster.textfiles.com/file/29292/2014.06.x.org.tar/x.org/contrib/games/xconq/xconq-7.2.2.tar.gz |
| xephem-3.5.2.tar.gz | 2523508 | 9428730df22dbeeb56364711f73bdcfed4a37796c39b7b7c556b78c807d283b8 | https://discmaster.textfiles.com/file/43801/alaplap_2002-01.iso/fokusz/adat/xephem-3.5.2.tar.gz |
| gimp-0.54.1.tar.gz | 364878 | f74cb9d2aa391fcf3424ac999ad78f0b0aa697dbbb890b8223b5197b6caa5e81 | https://discmaster.textfiles.com/file/18153/ftp.srk.fer.hr.tar/ftp.srk.fer.hr/pub/graphics/gimp-0.54.1.tar.gz |

- The gimp archive has a link `gimp/app/core -> /dev/null`. Unpack with `--exclude gimp/app/core`.
- The xlincity 1.06 archive is not necessary: LinCity 1.09 has the X11 target.

## X11 and Motif libraries

- Xnext (X11R6.3) has only dynamic frameworks. The recipes link the static libraries of Cub'X-Window.
- Xlib and Xaw apps: the Cub'X `X11R6` tree (`include/`, `lib/*.a`). The Xaw link also needs `-lSM -lICE`.
- Motif apps: the Cub'X `X11R5` tree. It holds Motif 1.2 (`libXm.a`) and the X11R5 `libXt` and `libX11`.
- Copy these trees into the build VM for the build only. The Motif-linked binaries contain Motif.
  Do not publish them, and do not put them in git or in release-staging.
- The X11R5 `libXext` has no MIT-SHM client calls.

## OPENSTEP porting notes

- There is no C++ compiler. LinCity's two C++ forms (`new[]`, `delete[]`) change to `malloc` and `free`.
- `<dirent.h>` is empty without `_POSIX_SOURCE`. Use `<sys/dir.h>` and `#define dirent direct`.
- The System framework has no `putenv`, `mkfifo`, `setsid`, `waitpid` or `strdup`, and no `pid_t` or `mode_t`.
  The XEphem and GIMP recipes write small compat files for them.
- `-ffast-math` gives x87 forms that the cctools assembler rejects.
- There is no System V shared memory. `mmap` maps a file only over memory that `vm_allocate` gave first.
  The GIMP recipe uses this to give `shmget` and `shmat` on top of files in `/tmp`.

## Install layout (user VM)

```
/LocalDisk/Apps/X11/<app>/     bin/, data or lib, COPYING, README
/LocalDisk/Apps/X11/bin/<cmd>  wrapper: DISPLAY defaults to :0
```

- `xlincity`: data in `lincity/data` (compiled-in `LIBDIR`).
- `xconq`: the wrapper sets `XAPPLRESDIR=/LocalDisk/Apps/X11/xconq/app-defaults/`.
- `xephem`: the wrapper adds `-xrm "XEphem.ShareDir: /LocalDisk/Apps/X11/xephem"`.
- `gimp`: `gimprc` is in `gimp/lib`. Plug-ins are in `gimp/lib/plug-ins`.
- `/usr/X11R6` does not change, because Cub'X owns it.

## Launchers

`launcher/make-x11-launcher.sh` makes a Workspace bundle for an X11 app (see `launcher/README.md`).
The user VM has `LinCity.app`, `Xconq.app`, `XEphem.app` and `GIMP.app` in `/LocalDisk/Apps/X11`, with links in `/LocalApps`.
A double-click starts Cub'X if necessary, then the app.

- Test 1 (Cub'X stopped, `open /LocalApps/XEphem.app`): pass. The launcher started Cub'X, then XEphem.
- Test 2 (Cub'X running, `open` on each launcher): pass for LinCity, Xconq and XEphem.
- Workspace shows the three icons in File Viewer.
- Test 3 (Cub'X running, `open /LocalApps/GIMP.app`): pass. GIMP started, and the full GIMP test passed.
- The GIMP icon is GIMP's own paintbrush tool image on a canvas (`launcher/mkicon-gimp.py`).
- Bowman places each new window by hand: it shows an outline and waits for a click.
  While it waits, it grabs the X server. Other X apps and the launchers' display check wait until the click.

## Build

```
sh build-lincity.sh /usr/local/cubx-build/X11R6            # in LinCity-1.09
sh build-xconq.sh   /usr/local/cubx-build/X11R6 /src/out   # in xconq-7.2.2
sh build-xephem.sh  /usr/local/cubx-build/X11R5 /src/out   # in xephem-3.5.2
sh build-gimp.sh    /usr/local/cubx-build/X11R5 /src/out   # in gimp
```

## GIMP

Test result under Cub'X with Bowman (2026-12-03, `build-gimp.sh` at commit fcfdaf4 or later):

- File > New, paintbrush strokes, the right-button image menu, Filters > Effects > Invert (a plug-in),
  Alt+I (Invert), File > Save as TGA, and a load of that TGA (file name as argument): pass.
- Color > Palette and Brushes > Select Brushes open and close: pass. They also open again after a close with the window manager button.
- The same build passes the same test under Xnext (X11R6.3) with twm in a build VM.

Problems that the earlier build had, and their causes:

| Problem | Cause | Fix in `build-gimp.sh` |
|---|---|---|
| The right button gave no image menu | Cub'X maps the right button to X button 2 (`xmodmap -pp`). GIMP scrolls on button 2 and opens the menu on button 3. | GIMP reads the pointer map at start. The menu uses the right button. Scrolling uses the middle button. |
| Alt accelerators did nothing | Cub'X puts Alt and Meta on Mod2 (`xmodmap -pm`). Motif reads `Alt<Key>` as Mod1. | GIMP finds the modifier of Meta_L or Alt_L at start and writes it into each plug-in accelerator. |
| Color > Palette opened again after a window manager close ended GIMP (SIGBUS) | GIMP 0.54 kept the old palette entries, but the new palette had no current colour. | The new palette starts from the standard entries. |
| Color > Palette ended GIMP (SIGBUS) | The palette, brush and color dialogs asked for a MIT-SHM XImage. The XShm stub gives NULL, and GIMP used it. | `image_buf_create` uses MIT-SHM only when the server and the `mitShm` resource allow it. |
| After a crash or a close, GIMP spun and ignored SIGTERM | `fatal_error` calls X again after the X connection is lost, or inside a signal handler. | `main.c` calls `openstep_quick_exit`. It removes the shm files of the process and exits. |
| "Painting does not work" | Not a GIMP fault. Under Cub'X, pointer grabs and motion events work (test program). Strokes paint when the drag has motion events. | None. |

Known limits:

- The Bowman close button closes one GIMP window, because it now sends WM_DELETE_WINDOW (`Delete`, see
  "Bowman close button" in `../archive-software.md`). With the old `Destroy` binding, it ended GIMP.
- Bowman places each new GIMP window by hand: click once to place the window.
- GIMP uses an 8-bit private colormap. Its colours show correctly only while a GIMP window has the focus.
- From the launcher, the Save dialog starts in the home directory.
- 0.54.1 has no palette files. The Color Palette shows the standard colours.

Build notes:

- The jpeg, png, tiff and xpm plug-ins do not build: OPENSTEP has no libjpeg, libpng, libtiff or libXpm.
  The staged `gimprc` lists only the gif, tga and gbrush file plug-ins.
- MIT-SHM is off by default (resource `mitShm`).
- The build takes about 4 minutes in a build VM. The guest has no gdb. To find a crash, a temporary
  SIGBUS handler printed `sc_eip`, and `nm -n` on the unstripped `app/gimp` gave the function.
