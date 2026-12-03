#!/bin/sh
# build-xconq.sh: build Xconq 7.2.2 (X11/Athena interface) in an OPENSTEP 4.2 build VM.
#   cd xconq-7.2.2 && sh build-xconq.sh X11DIR [STAGEDIR]
# With STAGEDIR, the script also copies the install tree (PREFIX layout) into STAGEDIR/xconq.
# X11DIR holds include/ and lib/*.a of an X11R6 tree with Xaw, Xmu, Xpm and Xext
# (for example the Cub'X-Window X11R6 tree). The binary links them statically.
# PREFIX is fixed at build time: the game reads its data from PREFIX/lib/xconqdir.
X=$1; [ -n "$X" ] || { echo "usage: sh build-xconq.sh X11DIR"; exit 64; }
PREFIX=${PREFIX:-/LocalDisk/Apps/X11/xconq}
CC=/usr/local/bin/gcc-4.2
MAKE=/usr/local/bin/gnumake
PATH=/usr/local/bin:$PATH; export PATH
[ -f Makefile ] || CC=$CC ./configure --prefix=$PREFIX i386-next-nextstep3 || exit 1
# OPENSTEP <netinet/in.h> needs u_long and u_short from <sys/types.h> first.
if grep '^#include <sys/types.h>' kernel/unix.c >/dev/null; then :; else
  sed 's|^#include <sys/file.h>|#include <sys/types.h>\
#include <sys/file.h>|' kernel/unix.c > kernel/unix.c.new && mv kernel/unix.c.new kernel/unix.c
fi
FLAGS="CC=$CC CFLAGS=-O2 X11_INCLUDE_FLAGS=-I$X/include XPM_INCLUDE_FLAGS=-I$X/include/X11 LDFLAGS=-L$X/lib"
for d in kernel SelFile; do
  (cd $d && $MAKE $FLAGS) || exit 1
done
# The static Xt of X11R6 needs the session libraries SM and ICE.
(cd x11 && $MAKE $FLAGS xconq "XAW_LIB=-lXaw -lXmu -lXt -lSM -lICE -lXext -lX11 -lm") || exit 1
echo built x11/xconq
S=$2; [ -n "$S" ] || exit 0
D=$S/xconq; rm -rf $D
/bin/mkdirs $D/bin $D/app-defaults $D/lib/xconqdir/lib $D/lib/xconqdir/lib-x11 $D/lib/xconqdir/scores || exit 1
cp x11/xconq $D/bin/ && strip $D/bin/xconq || exit 1
cp x11/Xconq.ad $D/app-defaults/Xconq && cp x11/Xconq-co.ad $D/app-defaults/Xconq-color || exit 1
cp lib/*.g lib/*.dir lib/*.imf lib/news.txt $D/lib/xconqdir/lib/ || exit 1
cp lib-x11/README $D/lib/xconqdir/lib-x11/ && cp COPYING README $D/ || exit 1
chmod -R a+rX,go-w $D && chmod 1777 $D/lib/xconqdir/scores
echo staged $D
