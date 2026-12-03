#!/bin/sh
# build-xephem.sh: build XEphem 3.5.2 (Motif 1.2) in an OPENSTEP 4.2 build VM.
#   cd xephem-3.5.2 && sh build-xephem.sh MOTIFDIR [STAGEDIR]
# MOTIFDIR holds include/ (X11 and Xm headers) and lib/ with libXm.a, libXt.a, libXext.a and libX11.a
# of one X release (for example the X11R5 tree of Cub'X-Window, which has Motif 1.2).
# No -ffast-math: gcc 4.2 then emits x87 forms that the cctools assembler rejects.
# The binary links them statically. Do not publish it: it holds the Motif library.
# With STAGEDIR, the script copies the install tree into STAGEDIR/xephem.
M=$1; [ -n "$M" ] || { echo "usage: sh build-xephem.sh MOTIFDIR [STAGEDIR]"; exit 64; }
CC=/usr/local/bin/gcc-4.2
MAKE=/usr/local/bin/gnumake
PATH=/usr/local/bin:$PATH; export PATH
(cd libastro && $MAKE CC=$CC "CFLAGS=-O2") || exit 1
(cd libip && $MAKE CC=$CC "CFLAGS=-O2 -I../libastro") || exit 1
cd GUI/xephem || exit 1
# openstep.h: declarations that the OPENSTEP headers keep in other places.
cat > openstep.h <<'H'
#include <sys/types.h>
#include <sys/file.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/wait.h>
#ifndef O_NONBLOCK
#define O_NONBLOCK O_NDELAY
#endif
/* The NeXT wait macros take a union wait. XEphem passes an int. */
#undef WIFEXITED
#undef WEXITSTATUS
#undef WIFSIGNALED
#undef WTERMSIG
#define WIFEXITED(s) (((s) & 0177) == 0)
#define WEXITSTATUS(s) (((s) >> 8) & 0377)
#define WIFSIGNALED(s) (((s) & 0177) != 0 && ((s) & 0177) != 0177)
#define WTERMSIG(s) ((s) & 0177)
H
# openstep.c: POSIX functions that the OPENSTEP 4.2 System framework does not have.
cat > openstep.c <<'C'
#include <sys/types.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <sys/ioctl.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
extern char **environ;
int putenv(char *s)
{
    char *eq = strchr(s, '='), **e, **n;
    int len, i;
    if (eq == NULL) return -1;
    len = eq - s + 1;
    for (e = environ; *e; e++)
        if (strncmp(*e, s, len) == 0) { *e = s; return 0; }
    i = e - environ;
    n = (char **) malloc((i + 2) * sizeof(char *));
    if (n == NULL) return -1;
    memcpy(n, environ, i * sizeof(char *));
    n[i] = s; n[i + 1] = NULL;
    environ = n;
    return 0;
}
int mkfifo(const char *path, int mode) { return mknod(path, S_IFIFO | (mode & 07777), 0); }
int waitpid(int pid, int *status, int options)
{
    return wait4(pid, (union wait *) status, options, NULL);
}
int setsid(void)
{
    int fd = open("/dev/tty", O_RDWR);
    if (fd >= 0) { ioctl(fd, TIOCNOTTY, 0); close(fd); }
    setpgrp(0, getpid());
    return getpid();
}
C
$CC -O2 -c openstep.c -o openstep-compat.o || exit 1
$MAKE -k -f Makefile.smple CC=$CC \
  "CFLAGS=-include openstep.h -I../../libastro -I../../libip -O2 -I$M/include" \
  "LDFLAGS=-L../../libastro -L../../libip -L$M/lib" \
  "LIBS=openstep-compat.o -lXm -lXt -lXext -lX11 -lastro -lip -lm" xephem || exit 1
echo built GUI/xephem/xephem
S=$2; [ -n "$S" ] || exit 0
D=$S/xephem; rm -rf $D
/bin/mkdirs $D/bin || exit 1
cp xephem $D/bin/ && strip $D/bin/xephem || exit 1
# No app-defaults file: fallbacks.c holds the resources. Start xephem with
#   -xrm "XEphem.ShareDir: PREFIX" so that it finds auxil, catalogs, fifos and fits.
gnutar cf - auxil catalogs fifos fits | (cd $D && gnutar xf -) || exit 1
cp xephem.man $D/
cp ../../Copyright ../../README $D/
chmod -R a+rX,go-w $D
echo staged $D
