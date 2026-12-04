# X11 app launchers

`make-x11-launcher.sh` makes a Workspace bundle `NAME.app` for an X11 app. A double-click
on the bundle (or `open NAME.app`) starts the app on the Cub'X-Window display `:0`.
If no X display answers, the launcher starts `/LocalApps/CubXWindow.app` first and waits at
most 120 s for it.

## Files

- `x11launcher.c`: the bundle executable. It starts `Resources/launch.sh` with `/bin/sh` and exits.
  Workspace runs only Mach-O programs, not shell scripts ("Cannot exec ...: not a valid program").
- `launch.sh.in`: the launch script. `@CMD@` becomes the app command.
- `make-x11-launcher.sh`: builds one bundle.
- `png2nexttiff.py`: makes a 48x48 icon TIFF on the Mac (uncompressed RGBA, premultiplied alpha).
- `imf2png.py`, `mkicons.py`: draw the LinCity, Xconq and XEphem icons on the Mac (Python with Pillow).

## Make a launcher (build VM)

```
cd launcher
sh make-x11-launcher.sh XEphem /LocalDisk/Apps/X11/bin/xephem XEphem.tiff /src/launchers
```

Then copy `/src/launchers/XEphem.app` to `/LocalDisk/Apps/X11/` in the user VM, and link it:
`ln -s /LocalDisk/Apps/X11/XEphem.app /LocalApps/XEphem.app`.

## Workspace traps

- Workspace accepts an app only if its executable has an `__ICON` segment, with the sections
  `__header` and `app`. Without it, Workspace logs "Cannot exec NAME.app: (not a valid program)".
  The script links each stub with `-segcreate`, so each launcher has its own executable.
- With Bowman, each new X window waits for a placement click, and Bowman grabs the server
  meanwhile. A launcher that starts during that time waits in its display check until the click.
- The launch log is `/tmp/x11launch.$USER.log`.

## Icons in use

- LinCity: its own `university.csi` tile with `colour.pal` (48x48).
- Xconq: its own `city20-c` and `tank-c` images from `lib/std-c.imf` on a green hex.
- XEphem: no icon in the source. A drawn sky dome with stars and a ringed planet.
- GIMP: its own paintbrush tool image (`brush_bits` in `app/pixmaps.h`) on a canvas with a red stroke (`mkicon-gimp.py`).
