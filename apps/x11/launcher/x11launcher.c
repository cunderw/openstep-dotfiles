/*
 * x11launcher.c: the executable of an X11 launcher bundle (Name.app/Name).
 *
 * Workspace starts only Mach-O programs, not shell scripts ("not a valid program").
 * This stub finds Resources/launch.sh next to itself, starts it with /bin/sh in
 * its own process group, and exits at once.
 *
 * Build: gcc-4.2 -O2 -o x11launcher x11launcher.c && strip x11launcher
 */
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <sys/param.h>
#include <libc.h>

int main(int argc, char **argv)
{
    char path[MAXPATHLEN];
    char *slash;

    if (argc < 1 || strlen(argv[0]) > MAXPATHLEN - 32)
        return 1;
    strcpy(path, argv[0]);
    slash = strrchr(path, '/');
    if (slash)
        *slash = '\0';
    else
        strcpy(path, ".");
    strcat(path, "/Resources/launch.sh");

    switch (fork()) {
    case -1:
        return 1;
    case 0:
        setpgrp(0, getpid());
        execl("/bin/sh", "sh", path, (char *) 0);
        _exit(127);
    }
    return 0;
}
