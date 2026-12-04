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
extern int gimp_popup_button, gimp_scroll_button;
void openstep_buttons_init(void *display);
char *openstep_accel(const char *a);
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
# Mouse buttons. GIMP opens its image menu on button 3 and scrolls on button 2. The Cub'X
# server maps the right button to button 2 (xmodmap -pp: physical 2 -> 3, physical 3 -> 2),
# so the right button scrolled and the image menu never opened. GIMP now reads the pointer
# map at start: the image menu uses the button that the right (third physical) button sends,
# and scrolling uses the button that the middle one sends.
# Alt accelerators. The gimprc gives plug-in accelerators as "Alt<Key>I", and Motif reads Alt
# as Mod1. Cub'X puts Alt_L, Alt_R, Meta_L and Meta_R on Mod2 (xmodmap -pm), so they did
# nothing. GIMP now finds the modifier of Meta_L or Alt_L at start, and openstep_accel
# writes that modifier (for example "Mod2<Key>I") into each plug-in accelerator.
cat > compat/openstep-buttons.c <<'C'
#include <X11/Xlib.h>
#include <X11/keysym.h>
#include <stdlib.h>
#include <string.h>
int gimp_popup_button = 3, gimp_scroll_button = 2;
static char alt_mod[8] = "Alt";
static int alt_modifier(Display *d)
{
    XModifierKeymap *m = XGetModifierMapping(d);
    KeyCode want[2]; int i, k, w, r = 0;
    if (!m) return 0;
    want[0] = XKeysymToKeycode(d, XK_Meta_L);
    want[1] = XKeysymToKeycode(d, XK_Alt_L);
    for (w = 0; w < 2 && !r; w++)
        for (i = Mod1MapIndex; i <= Mod5MapIndex && !r; i++)
            for (k = 0; k < m->max_keypermod; k++)
                if (want[w] && m->modifiermap[i * m->max_keypermod + k] == want[w]) { r = i; break; }
    XFreeModifiermap(m);
    return r;
}
void openstep_buttons_init(void *display)
{
    unsigned char map[16]; int mod;
    int n = XGetPointerMapping((Display *) display, map, 16);
    if (n >= 3 && map[2] >= 1 && map[2] <= 5 && map[1] >= 1 && map[1] <= 5 && map[1] != map[2]) {
        gimp_popup_button = map[2];
        gimp_scroll_button = map[1];
    }
    mod = alt_modifier((Display *) display);
    if (mod > Mod1MapIndex) { strcpy(alt_mod, "Mod1"); alt_mod[3] = '1' + mod - Mod1MapIndex; }
}
/* openstep_accel: a malloc copy of accelerator A, with each "Alt" changed to the Alt modifier. */
char *openstep_accel(const char *a)
{
    const char *p; char *r, *q; int n = 0;
    for (p = a; (p = strstr(p, "Alt")) != NULL; p += 3) n++;
    r = malloc(strlen(a) + n * 2 + 1);
    if (!r) return NULL;
    for (q = r; *a; )
        if (strncmp(a, "Alt", 3) == 0) { strcpy(q, alt_mod); q += strlen(alt_mod); a += 3; }
        else *q++ = *a++;
    *q = 0;
    return r;
}
C
$CC -O2 -I$M/include -c compat/openstep-buttons.c -o compat/openstep-buttons.o || exit 1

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
if egrep 'openstep_buttons_init' app/main.c > /dev/null; then :; else
  sed -e 's|^  /\* Handle Xt errors \*/|  openstep_buttons_init (XtDisplay (toplevel));\
&|' app/main.c > app/main.c.new && mv app/main.c.new app/main.c
fi
sed -e 's|^    menu = XmCreatePopupMenu (parent, "_popup", args, n);|    { menu = XmCreatePopupMenu (parent, "_popup", args, n); XtVaSetValues (menu, XmNwhichButton, gimp_popup_button, NULL); }|' \
    app/buildmenu.c > app/buildmenu.c.new && mv app/buildmenu.c.new app/buildmenu.c
sed -e 's|bevent->button == 2|bevent->button == gimp_scroll_button|' \
    app/disp-callbacks.c > app/disp-callbacks.c.new && mv app/disp-callbacks.c.new app/disp-callbacks.c
for f in gdisplay scroll; do
  if egrep gimp_scroll_button app/$f.c > /dev/null; then continue; fi
  sed -e 's|Button2MotionMask|(gimp_scroll_button == 3 ? Button3MotionMask : Button2MotionMask)|' \
      app/$f.c > app/$f.c.new && mv app/$f.c.new app/$f.c
done
sed -e 's|xstrdup (accelerator)|openstep_accel (accelerator)|' \
    app/plug_in.c > app/plug_in.c.new && mv app/plug_in.c.new app/plug_in.c
for f in main buildmenu disp-callbacks gdisplay scroll plug_in; do
  egrep 'gimp_(scroll|popup)_button|openstep_buttons_init|openstep_accel' app/$f.c > /dev/null || { echo "$f.c button patch failed"; exit 1; }
done
# The palette, brush and color dialogs ask image_buf_create for a MIT-SHM XImage (type 1).
# XShmCreateImage (stub) gives NULL, and GIMP used it: SIGBUS at Color > Palette.
# Type -1 asks for MIT-SHM only when the server and the mitShm resource allow it.
if egrep 'type = -1; /\* openstep' app/image_buf.c > /dev/null; then :; else
  sed -e 's|^  buf = image_buf_create_ximage (type, color, width, height);|  if (type == 1) type = -1; /* openstep */\
&|' app/image_buf.c > app/image_buf.c.new && mv app/image_buf.c.new app/image_buf.c
fi
egrep 'type = -1; /\* openstep' app/image_buf.c > /dev/null || { echo "image_buf.c patch failed"; exit 1; }
# A window manager close (WM_DELETE_WINDOW) destroys the Color Palette. palette_free then
# keeps the entry list, but a new palette starts with no current colour and the next
# Color > Palette read a NULL pointer (SIGBUS in palette_calc_scrollbar). The new palette
# now starts from the standard entries.
sed -e 's|^      entries = palette->entries;$|      entries = NULL; /* openstep */|' \
    app/palette.c > app/palette.c.new && mv app/palette.c.new app/palette.c
egrep 'entries = NULL; /\* openstep' app/palette.c > /dev/null || { echo "palette.c patch failed"; exit 1; }
sed -e "s|search_in_path (\"/usr/local/lib/gimp\", \"gimprc\")|search_in_path (\"$PREFIX/lib\", \"gimprc\")|" \
    app/gimprc.c > app/gimprc.c.new && mv app/gimprc.c.new app/gimprc.c

INC="-include $top/compat/openstep.h -I$top/compat -I$top -I$M/include"
# libgimp.a carries the shm functions for every plug-in. Make it first, so make keeps it.
(cd plug-ins && $CC -O2 $INC -c gimp.c -o gimp.o && rm -f libgimp.a && \
   ar rc libgimp.a gimp.o $top/compat/openstep-shm.o && ranlib libgimp.a) || exit 1
# -k: the jpeg, png and tiff plug-ins need libraries that the guest does not have.
(cd plug-ins && $MAKE -k -f Makefile.std CC=$CC "CFLAGS=-O2 $INC" "LINCLUDE=-L$top/compat/lib -L$M/lib")
(cd app && $MAKE -k -f Makefile.std CC=$CC "CFLAGS=-O2 $INC" "INCLUDE=$INC" "LINCLUDE=-L$M/lib" \
   "LIBS=$top/compat/openstep-shm.o $top/compat/xshm-stub.o $top/compat/openstep-buttons.o -lXm -lXt -lXext -lX11 -lm") || exit 1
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
