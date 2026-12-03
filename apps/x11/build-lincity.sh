#!/bin/sh
# build-lincity.sh: build xlincity (LinCity 1.09, X11 version) in an OPENSTEP 4.2 build VM.
#   cd LinCity-1.09 && sh build-lincity.sh X11DIR
# X11DIR holds include/ and lib/*.a of an X11R6 tree (for example the Cub'X-Window X11R6 tree).
# The guest has no C++ compiler. The .cxx files are C, so gcc-4.2 compiles them with -x c.
# The binary links the X11 libraries statically. The data directory is fixed at build time.
set -e
X=$1; [ -n "$X" ] || { echo "usage: sh build-lincity.sh X11DIR"; exit 64; }
LIBDIR=${LC_LIBDIR:-/LocalDisk/Apps/X11/lincity/data}
CC=/usr/local/bin/gcc-4.2
CFLAGS="-O2 -x c -DLC_X11 -DLIBDIR=\"$LIBDIR\" -I$X/include"
# OPENSTEP: <dirent.h> is empty without _POSIX_SOURCE. readdir() returns "struct direct" from <sys/dir.h>.
if grep '^#include <dirent.h>' main.cxx >/dev/null; then
  sed 's|^#include <dirent.h>|#include <sys/dir.h>\
#define dirent direct|' main.cxx > main.cxx.new && mv main.cxx.new main.cxx
fi
# screen.cxx has two C++ new/delete pairs. Use malloc and free.
sed -e 's|char \*ss = new char\[(w+16)\*(h+16)\];|char *ss = (char *) malloc((w+16)*(h+16));|' \
    -e 's|delete /\* \[(w+16)\*(h+16)\] \*/ ss;|free(ss);|' screen.cxx > screen.cxx.new && mv screen.cxx.new screen.cxx
for s in main mouse screen mps typeinit engine transport market help lcx11; do
  $CC $CFLAGS -c $s.cxx -o x$s.o
done
$CC -o xlincity x*.o -L$X/lib -lXext -lX11 -lm
echo built xlincity
