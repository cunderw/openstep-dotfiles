/* deskrun PID USER CMD [ARG...]: run CMD as USER in the Mach bootstrap of task PID
   (the Workspace of the desktop login), so that CMD reaches the WindowServer.
   Runs as root. Same method as nxpbsync (openstep-clipsync). */
#include <mach/mach.h>
#include <pwd.h>
#include <libc.h>
#include <stdio.h>
#include <stdlib.h>

extern port_t bootstrap_port;

int main(int argc, char **argv)
{
    task_t task;
    port_t port;
    struct passwd *pw;

    if (argc < 4) {
        fprintf(stderr, "usage: deskrun PID USER CMD [ARG...]\n");
        return 2;
    }
    pw = getpwnam(argv[2]);
    if (pw == NULL) { fprintf(stderr, "deskrun: no user %s\n", argv[2]); return 1; }
    if (task_by_unix_pid(task_self(), atoi(argv[1]), &task) != KERN_SUCCESS) {
        fprintf(stderr, "deskrun: task_by_unix_pid failed (need root)\n"); return 1;
    }
    if (task_get_bootstrap_port(task, &port) != KERN_SUCCESS ||
        task_set_bootstrap_port(task_self(), port) != KERN_SUCCESS) {
        fprintf(stderr, "deskrun: cannot copy the bootstrap port\n"); return 1;
    }
    bootstrap_port = port;
    if (setgid(pw->pw_gid) < 0 || setuid(pw->pw_uid) < 0) { perror("deskrun: setuid"); return 1; }
    {
        static char h[1100], u[300], *env[4];
        sprintf(h, "HOME=%.1000s", pw->pw_dir);
        sprintf(u, "USER=%.200s", pw->pw_name);
        env[0] = h; env[1] = u; env[2] = "PATH=/usr/local/bin:/usr/ucb:/bin:/usr/bin:/usr/X11R6.3/bin"; env[3] = 0;
        chdir(pw->pw_dir);
        execve(argv[3], argv + 3, env);
    }
    perror("deskrun: exec");
    return 127;
}
