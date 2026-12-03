#!/bin/sh
# build-gimp.sh: build GIMP 0.54.1 (Motif 1.2) in an OPENSTEP 4.2 build VM.
#   cd gimp && sh build-gimp.sh MOTIFDIR [STAGEDIR]
# MOTIFDIR holds include/ (X11 and Xm headers) and lib/ with libXm.a, libXt.a, libXext.a and libX11.a
# of one X release (for example the X11R5 tree of Cub'X-Window). The binaries link them statically.
# Do not publish the binary: it holds the Motif library.
# With STAGEDIR, the script copies the install tree into STAGEDIR/gimp.
#
# OPENSTEP 4.2 has no System V shared memory. GIMP keeps every image in a shm segment and
# hands the segment ID to its plug-ins (separate programs). compat/openstep-shm.c gives
# shmget, shmat, shmdt and shmctl on top of files in /tmp: a segment is a file, and shmat maps it
# with MAP_SHARED. The OPENSTEP mmap only maps over memory that vm_allocate gave first.
# MIT-SHM is off by default (the Cub'X server has no such extension).
M=$1; [ -n "$M" ] || { echo "usage: sh build-gimp.sh MOTIFDIR [STAGEDIR]"; exit 64; }
PREFIX=${PREFIX:-/LocalDisk/Apps/X11/gimp}
CC=/usr/local/bin/gcc-4.2
MAKE=/usr/local/bin/gnumake
PATH=/usr/local/bin:$PATH; export PATH
top=`pwd`

/bin/mkdirs compat/sys || exit 1
cat > compat/sys/ipc.h <<'H'
#ifndef _OPENSTEP_SYS_IPC_H
#define _OPENSTEP_SYS_IPC_H
#include <sys/types.h>
typedef long key_t;
#define IPC_PRIVATE ((key_t) 0)
#define IPC_CREAT   01000
#define IPC_EXCL    02000
#define IPC_RMID    0
#define IPC_SET     1
#define IPC_STAT    2
#endif
H
cat > compat/sys/shm.h <<'H'
#ifndef _OPENSTEP_SYS_SHM_H
#define _OPENSTEP_SYS_SHM_H
#include <sys/ipc.h>
#define SHM_RDONLY 010000
struct shmid_ds { int shm_segsz; };
int shmget(key_t key, int size, int flags);
void *shmat(int id, const void *addr, int flags);
int shmdt(const void *addr);
int shmctl(int id, int cmd, struct shmid_ds *buf);
#endif
H
cat > compat/openstep-shm.c <<'C'
/* System V shared memory on top of files in /tmp, for OPENSTEP 4.2. */
#include <mach/mach.h>
#include <sys/types.h>
#include <sys/file.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <stdio.h>
#include <errno.h>
#include <unistd.h>
#include <string.h>
#include "sys/shm.h"
#define MAXSEG 256
static struct { vm_address_t addr; vm_size_t size; } seg[MAXSEG];
static int counter;
static int made[MAXSEG]; /* segments that this process made and did not remove yet */
static void segpath(int id, char *buf) { sprintf(buf, "/tmp/.gimp-shm-%d", id); }
static void remember(int id, int keep)
{
    int i;
    for (i = 0; i < MAXSEG; i++)
        if (keep ? made[i] == 0 : made[i] == id) { made[i] = keep ? id : 0; return; }
}
/* openstep_quick_exit: exit without X or Xt calls. GIMP's own exit path (fatal_error ->
   app_exit) calls X again, and after a lost X connection or in a signal handler it loops
   for ever. This removes the segment files of this process and ends it. The plug-ins get
   end of file on their pipes and stop. */
void openstep_quick_exit(const char *why)
{
    char p[64]; int i;
    for (i = 0; i < MAXSEG; i++) if (made[i]) { segpath(made[i], p); unlink(p); made[i] = 0; }
    write(2, "gimp: ", 6); write(2, why, strlen(why)); write(2, ", exit\n", 7);
    _exit(1);
}
int shmget(key_t key, int size, int flags)
{
    char p[64]; int id, fd;
    id = (getpid() << 8) | (++counter & 0xff);
    segpath(id, p);
    fd = open(p, O_RDWR | O_CREAT | O_TRUNC, 0600);
    if (fd < 0) return -1;
    if (size < 1) size = 1;
    if (lseek(fd, size - 1, 0) < 0 || write(fd, "", 1) != 1) { close(fd); unlink(p); return -1; }
    close(fd);
    remember(id, 1);
    return id;
}
void *shmat(int id, const void *addr, int flags)
{
    char p[64]; int fd, i; struct stat st; vm_address_t a = 0;
    segpath(id, p);
    fd = open(p, (flags & SHM_RDONLY) ? O_RDONLY : O_RDWR);
    if (fd < 0) return (void *) -1;
    if (fstat(fd, &st) < 0 || vm_allocate(task_self(), &a, st.st_size, TRUE) != KERN_SUCCESS) { close(fd); return (void *) -1; }
    if (mmap((caddr_t) a, st.st_size, (flags & SHM_RDONLY) ? PROT_READ : PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0) == -1) {
        vm_deallocate(task_self(), a, st.st_size); close(fd); return (void *) -1;
    }
    close(fd);
    for (i = 0; i < MAXSEG; i++) if (seg[i].addr == 0) { seg[i].addr = a; seg[i].size = st.st_size; break; }
    return (void *) a;
}
int shmdt(const void *addr)
{
    int i;
    for (i = 0; i < MAXSEG; i++)
        if (seg[i].addr == (vm_address_t) addr) {
            vm_deallocate(task_self(), seg[i].addr, seg[i].size);
            seg[i].addr = 0; return 0;
        }
    errno = EINVAL; return -1;
}
int shmctl(int id, int cmd, struct shmid_ds *buf)
{
    char p[64];
    if (cmd == IPC_RMID) { remember(id, 0); segpath(id, p); return unlink(p); }
    errno = EINVAL; return -1;
}
C
# Headers that OPENSTEP lacks or keeps empty without _POSIX_SOURCE.
cat > compat/dirent.h <<'H'
#include <sys/types.h>
#include <sys/dir.h>
#define dirent direct
H
echo '#include <stdlib.h>' > compat/malloc.h
cat > compat/values.h <<'H'
#include <limits.h>
#include <float.h>
#define BITSPERBYTE 8
#define MAXSHORT SHRT_MAX
#define MAXINT INT_MAX
#define MAXLONG LONG_MAX
#define MAXFLOAT FLT_MAX
#define MINFLOAT FLT_MIN
#define MAXDOUBLE DBL_MAX
#define MINDOUBLE DBL_MIN
H
# Some plug-in rules link with -lc. OPENSTEP has no libc.a, so give an empty one.
/bin/mkdirs compat/lib || exit 1
echo 'int openstep_empty_libc = 1;' > compat/empty.c && $CC -c compat/empty.c -o compat/empty.o && \
  rm -f compat/lib/libc.a && ar rc compat/lib/libc.a compat/empty.o && ranlib compat/lib/libc.a || exit 1
# openstep.h goes in front of every source file (-include).
cat > compat/openstep.h <<'H'
#include <sys/types.h>
#include <sys/file.h>
#include <sys/wait.h>
#include <fcntl.h>
#include <unistd.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#ifndef S_ISREG
#define S_ISREG(m) (((m) & S_IFMT) == S_IFREG)
#endif
#ifndef S_ISDIR
#define S_ISDIR(m) (((m) & S_IFMT) == S_IFDIR)
#endif
typedef int pid_t;
typedef unsigned short mode_t;
extern char *strdup(const char *);
extern void _exit(int);
int waitpid(int pid, int *status, int options);
void openstep_quick_exit(const char *why);
#undef WIFEXITED
#undef WEXITSTATUS
#undef WIFSIGNALED
#undef WTERMSIG
#define WIFEXITED(s) (((s) & 0177) == 0)
#define WEXITSTATUS(s) (((s) >> 8) & 0377)
#define WIFSIGNALED(s) (((s) & 0177) != 0 && ((s) & 0177) != 0177)
#define WTERMSIG(s) ((s) & 0177)
#ifndef O_NONBLOCK
#define O_NONBLOCK O_NDELAY
#endif
H
cat >> compat/openstep-shm.c <<'C'
#include <stdlib.h>
#include <string.h>
char *strdup(const char *s)
{
    char *d = malloc(strlen(s) + 1);
    if (d) strcpy(d, s);
    return d;
}
int waitpid(int pid, int *status, int options)
{
    return wait4(pid, (union wait *) status, options, NULL);
}
C
$CC -O2 -I$top/compat -c compat/openstep-shm.c -o compat/openstep-shm.o || exit 1
# The X11R5 libXext of Cub'X has no MIT-SHM client calls. GIMP asks XShmQueryVersion first,
# so these stubs say "no MIT-SHM", and GIMP never calls the others.
cat > compat/xshm-stub.c <<'C'
int XShmQueryVersion() { return 0; }
int XShmAttach() { return 0; }
int XShmDetach() { return 0; }
int XShmPutImage() { return 0; }
void *XShmCreateImage() { return 0; }
C
$CC -O2 -c compat/xshm-stub.c -o compat/xshm-stub.o || exit 1

cp config.h.std config.h || exit 1
rm -f app/*.o app/gimp plug-ins/*.o

# Install paths and the MIT-SHM default.
sed -e "s|\"~/:/usr/local/lib/gimp\"|\"~/:$PREFIX/lib\"|" \
    -e '/GimpNmitShm, GimpCMitShm/,/(XtPointer) True/s|(XtPointer) True|(XtPointer) False|' \
    app/resource.h > app/resource.h.new && mv app/resource.h.new app/resource.h
# A lost X connection (a window manager can kill the client) and SIGTERM call fatal_error,
# and its exit path calls X again: GIMP then spins and ignores SIGTERM. Exit at once instead.
sed -e 's|fatal_error ("an io occurred with x");|openstep_quick_exit ("lost the X connection");|' \
    -e 's|fatal_error ("%s caught", sig);|openstep_quick_exit (sig);|' \
    app/main.c > app/main.c.new && mv app/main.c.new app/main.c
egrep 'openstep_quick_exit' app/main.c > /dev/null || { echo "main.c patch failed"; exit 1; }
sed -e "s|search_in_path (\"/usr/local/lib/gimp\", \"gimprc\")|search_in_path (\"$PREFIX/lib\", \"gimprc\")|" \
    app/gimprc.c > app/gimprc.c.new && mv app/gimprc.c.new app/gimprc.c

INC="-include $top/compat/openstep.h -I$top/compat -I$top -I$M/include"
# libgimp.a carries the shm functions for every plug-in. Make it first, so make keeps it.
(cd plug-ins && $CC -O2 $INC -c gimp.c -o gimp.o && rm -f libgimp.a && \
   ar rc libgimp.a gimp.o $top/compat/openstep-shm.o && ranlib libgimp.a) || exit 1
# -k: the jpeg, png and tiff plug-ins need libraries that the guest does not have.
(cd plug-ins && $MAKE -k -f Makefile.std CC=$CC "CFLAGS=-O2 $INC" "LINCLUDE=-L$top/compat/lib -L$M/lib")
(cd app && $MAKE -k -f Makefile.std CC=$CC "CFLAGS=-O2 $INC" "INCLUDE=$INC" "LINCLUDE=-L$M/lib" \
   "LIBS=$top/compat/openstep-shm.o $top/compat/xshm-stub.o -lXm -lXt -lXext -lX11 -lm") || exit 1
echo built app/gimp

S=$2; [ -n "$S" ] || exit 0
D=$S/gimp; rm -rf $D
/bin/mkdirs $D/bin $D/lib/plug-ins $D/lib/brushes || exit 1
cp app/gimp $D/bin/ && strip $D/bin/gimp || exit 1
# Plug-ins: every program that built. jpeg, png, tiff and xpm need libraries that OPENSTEP lacks.
for f in plug-ins/*; do
  case $f in *.c|*.h|*.o|*.a|*.bak|*/Makefile*) continue;; esac
  [ -f "$f" ] && [ -x "$f" ] && cp "$f" $D/lib/plug-ins/ && strip "$D/lib/plug-ins/`basename $f`"
done
cp brushes/* $D/lib/brushes/
# gimprc: install paths, and no file-plug-in lines for the plug-ins that did not build.
sed -e "s|/usr/local/lib/gimp/brushes|$PREFIX/lib/brushes|" \
    -e "s|/usr/local/lib/gimp/plug-ins|$PREFIX/lib/plug-ins|" -e "s|\"\./:|\"|" \
    -e '/^file-plug-in  *\(jpeg\|png\|tiff\|xpm\) /d' gimprc > $D/lib/gimprc
cp COPYING README $D/
chmod -R a+rX,go-w $D
echo staged $D
