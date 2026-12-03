#!/bin/sh
# make-x11-launcher.sh: make a Workspace launcher bundle for an X11 app.
#   sh make-x11-launcher.sh NAME COMMAND ICON.tiff [OUTDIR]
# Run in the directory that holds x11launcher.c and launch.sh.in, on a system with
# a C compiler (CC, default /usr/local/bin/gcc-4.2). The result is OUTDIR/NAME.app
# (default OUTDIR: /LocalDisk/Apps/X11). Copy it to the target system as one tree.
# Example: sh make-x11-launcher.sh XEphem /LocalDisk/Apps/X11/bin/xephem XEphem.tiff /src/launchers
#
# Workspace accepts an app only if its Mach-O executable has an __ICON segment:
# section __header lists the app ("F<TAB>NAME.app<TAB>NAME<TAB>app") and section
# "app" holds the icon TIFF. So each launcher gets its own link of the stub.
if [ $# -lt 3 ]; then
  echo "usage: sh make-x11-launcher.sh NAME COMMAND ICON.tiff [OUTDIR]"; exit 64
fi
N=$1; CMD=$2; ICON=$3; DIR=${4:-/LocalDisk/Apps/X11}
CC=${CC:-/usr/local/bin/gcc-4.2}
for f in x11launcher.c launch.sh.in $ICON; do
  [ -f $f ] || { echo "missing $f"; exit 1; }
done
B=$DIR/$N.app
rm -rf $B
/bin/mkdirs $B/Resources || exit 1
T=/tmp/x11launcher.$$.hdr
TAB=`echo x | tr x '\011'`
echo "F${TAB}$N.app${TAB}$N${TAB}app" > $T
echo "F${TAB}$N${TAB}$N${TAB}app" >> $T
$CC -O2 -o $B/$N x11launcher.c \
  -Wl,-segcreate,__ICON,__header,$T -Wl,-segcreate,__ICON,app,$ICON || { rm -f $T; exit 1; }
rm -f $T
sed "s|@CMD@|$CMD|" launch.sh.in > $B/Resources/launch.sh || exit 1
cp $ICON $B/Resources/$N.tiff || exit 1
cat > $B/Resources/Info-nextstep.plist <<P
{
    NSExecutable = "$N";
    NSIcon = "$N.tiff";
}
P
chmod 755 $B $B/Resources $B/$N $B/Resources/launch.sh
chmod 644 $B/Resources/$N.tiff $B/Resources/Info-nextstep.plist
echo made $B
