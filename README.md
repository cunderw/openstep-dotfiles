# openstep-dotfiles

Shell setup and a cron job runner for an OPENSTEP 4.2 (Intel) guest.

## Sibling repositories

| Repository | Content |
|---|---|
| [openstep-qemu-env](https://github.com/cunderw/openstep-qemu-env) | QEMU start scripts and the `guest` control script. |
| [openstep-xtools](https://github.com/cunderw/openstep-xtools) | Cross toolchain (clang on the Mac, assembler and linker in the guest). |
| [openstep-claude](https://github.com/cunderw/openstep-claude) | Claude Code on OPENSTEP. It contains the `claude` launcher (`tools/claude`). |
| [openstep-dotfiles](https://github.com/cunderw/openstep-dotfiles) | This repository. |
| [openstep-clipsync](https://github.com/cunderw/openstep-clipsync) | Shared clipboard for the Mac and the guest. |

## Content

| File | Function |
|---|---|
| `.bashrc` | Puts `/usr/local/bin` in `PATH`. Sets a two-line colour prompt: exit code, user, host, directory, git branch, time. Sets the history, the aliases and the bash-completion hook. Reads `~/.bashrc.local` last. |
| `.inputrc` | Readline settings: Tab completion, history search on Up and Down, 8-bit characters. |
| `tools/fetch-bash-completion.sh` | Mac script. It downloads bash-completion 1.3 and makes the archive for `install.sh`. |
| `.bash_profile` | Login bash: reads `.profile`, then `.bashrc`. |
| `pkg/runonce.sh` | Cron job runner. It runs `/usr/local/var/pkg/job.sh` one time. |
| `pkg/crontab.line` | The `/usr/lib/crontab` line that starts `runonce.sh` each minute as root. |
| `pkg/jobs/bash.sh`, `pkg/jobs/openssh.sh` | Example jobs: build bash or OpenSSH with [openstep-pkg](https://github.com/turbolent/openstep-pkg). |
| `sshd/setup.sh` | Sets up the OpenSSH server in the guest (host keys, `sshd` user, boot start, key login). See `sshd/README.md`. |
| `termcap/modern-terms.cap` | Termcap entries for modern terminal names, for example `xterm-256color`, `screen-256color`, `tmux-256color` and `xterm-kitty`. |
| `apps/install-netsurf.sh` | Mac script. It installs the prebuilt NetSurf browser in the guest (see below). |
| `apps/archive-software.md` | Archive software tested in a build VM (X11, Python, Perl, players, Doom and others): sources, sha256, licences, results. |
| `apps/install-archive-software.sh` | Mac script. It installs those items in a guest from downloaded archives. It is idempotent. |
| `apps/archive-software-urls.txt` | The download list (`ITEM URL`) for `install-archive-software.sh`. |
| `apps/emacs-wrapper.sh` | Emacs start wrapper. The Emacs dump crashes on this system, so the wrapper runs the undumped `temacs`. |
| `apps/deskrun.c` | Root helper for tests: runs a command as a user in the desktop Mach bootstrap, so GUI apps reach the WindowServer. |
| `bin/uname` | A small `uname` in plain `sh`. The guest has none. It reads `hostinfo`, `hostname` and `/usr/lib/NextStep/software_version`. Options: `-a -s -n -r -v -m -p`. `-m` and `-p` give `i386`. Install it as `/usr/local/bin/uname`, mode 755. |
| `bin/neofetch` | neofetch 7.1.0, patched for OPENSTEP (see below). |
| `patches/neofetch-openstep.diff` | The patch, as a diff against neofetch 7.1.0. |
| `install.sh` | Installs the files above in the guest. |

Fixes for this setup go to the fork https://github.com/cunderw/openstep-pkg.

The prompt colours need an ANSI terminal: a Mac terminal (telnet, ssh, the guest PTY) or an xterm-compatible guest terminal.
OPENSTEP Terminal.app shows a plain prompt.

## Requirements

- bash in the guest at `/usr/local/bin/bash` (for example from openstep-pkg).
- For the cron runner: root.

## Install

Copy this directory into the guest. Then run, in the guest:

```sh
cd openstep-dotfiles
sh install.sh            # as your user: the dotfiles in your home directory
sh install.sh            # as root: the dotfiles in root's home directory, plus the cron runner
```

The installed files belong to the user that runs `install.sh`. Run it as each user that needs the dotfiles.
`sh install.sh DIRECTORY` installs into a different home directory.

`install.sh` copies an old file to `NAME.bak` before it writes a new one. Files that are the same stay unchanged.
As root, it also copies `runonce.sh` to `/usr/local/var/pkg/` and adds `pkg/crontab.line` to `/usr/lib/crontab`.
It makes a copy of `/usr/lib/crontab` first.
As root, it also unpacks the bash-completion archive, if it is in the current directory (see above).
As root, it also adds the termcap entries (see below).

## NetSurf web browser

`apps/install-netsurf.sh` installs a prebuilt NetSurf 3.12 development build in the guest.
turbolent made the OPENSTEP port: https://github.com/turbolent/netsurf-openstep. NetSurf is free software under the GPL.
This repository does not hold the binary.

1. Start the guest.
2. On the Mac, run `sh apps/install-netsurf.sh /path/to/guest`. The path is the `guest` script of openstep-qemu-env.
   You can set the environment variable `GUEST` instead.
3. The script downloads the release archive and checks a pinned SHA-256 value.
4. The script checks that the archive has no absolute path and no `..`.
5. The script copies the archive into the guest and unpacks `NetSurf.app` into `/LocalApps`. It makes `/LocalApps` (mode 755) if it does not exist. It sets the modes (directories and the program 755, other files 644).
6. In Workspace Manager, open `/LocalApps/NetSurf.app`.

The app has its own fonts and CA certificates. It needs no compiler and no library in `/usr/local`.

NetSurf uses the DNS settings of the system. If every site reports "could not resolve hostname":

1. Create `/etc/resolv.conf` with a reachable name server. For the QEMU user network, write `nameserver 10.0.2.3`.
2. Send `SIGHUP` to the process in `/etc/lookupd.pid`.

## Shell features

`.bashrc` reads only the `PATH` line in a non-interactive shell. The other settings are for interactive shells.

- **History.** 10000 lines. `HISTCONTROL=ignoreboth` drops duplicates and lines that start with a space.
  `histappend` and `history -a` in `PROMPT_COMMAND` write each command at once. Parallel shells share the history.
- **Aliases.** `ll`, `la`, `..` and `...`.
- **GNU tools.** At shell start, `.bashrc` runs `ls --version` and `grep --version`. If the output says GNU
  (or `coreutils` for ls 5.0), it sets `ls --color=auto` and `grep --color=auto`. It also runs `dircolors -b` when `dircolors` exists.
  dircolors 5.0 does not know `TERM=xterm-256color` and gives an empty `LS_COLORS`. Then `.bashrc` runs it again with `TERM=xterm`.
  If GNU `ls` is not present, `ls` is an alias for `ls -F`.
  If `gnutar` (GNU tar 1.15.1 from openstep-pkg) exists, `tar` is an alias for `gnutar` in interactive shells.
- **Git branch.** If `git` is in `PATH`, the prompt shows the branch in yellow after the directory.
  The prompt reads `.git/HEAD` in each directory up to `/`. It never starts `git`, because a process start is slow in the guest.
  A detached HEAD shows seven characters of the commit. A worktree or a submodule (`.git` is a file) also works.
- **`~/.bashrc.local`.** Put your own settings in this file. `.bashrc` reads it last. `install.sh` never changes it.

### Readline settings (`.inputrc`)

bash 3.2 has readline 5.2. This version has no `colored-stats`, so `.inputrc` does not set it.

- Tab ignores case, lists all matches on the first Tab, and adds `/` to a symbolic link to a directory.
- Up and Down search the history for the text before the cursor.
- `input-meta`, `output-meta` and `meta-flag` are on, and `convert-meta` is off. NeXTSTEP accented characters stay intact.
- Case-insensitive completion works only for the last part of a path that readline completes itself.
  It does not work for command names, and it does not work for completions that bash-completion generates.
  Bash 3.2 compares those names with case.

### bash-completion

`.bashrc` loads bash-completion 1.3 from `/usr/local/share/bash-completion`. This is the last release for bash 3.2.
The load adds about 0.6 s to the start of an interactive shell in the emulated guest (measured: 0.5 s without, 1.1 s with).
This is below the 1 s limit, so `.bashrc` loads all 186 completion files. To load fewer, set `BASH_COMPLETION_DIR` to a directory with links to the files you want, before the load.

The guest has no `uname`. `.bashrc` defines a function `uname` that answers `Darwin` only while bash-completion loads.
The guest has no `MANPATH`, so `man` completes command names.

bash-completion 1.3 has no git completion. If `git` is in `PATH`, `.bashrc` loads `git-completion.bash`
from `/usr/local/share/git-core/contrib/completion/` or from `/usr/local/share/bash-completion/`, when the file exists there.

This repository does not hold the bash-completion source. To install it:

1. On the Mac, run `sh tools/fetch-bash-completion.sh`. It downloads the GitHub archive of tag 1.3 and checks a pinned SHA-256 value
   (upstream publishes no checksum). It writes `bash-completion-1.3-openstep.tar.gz` in a format that the OPENSTEP `tar` reads.
2. Copy the archive into the `openstep-dotfiles` directory in the guest.
3. In the guest, run `sh install.sh` as root. It unpacks the archive to `/usr/local/share/bash-completion`.
   Without the archive, `install.sh` skips this step, and `.bashrc` loads no completions.

## Termcap entries for modern terminals

The OPENSTEP 4.2 termcap has no entry for `xterm-256color`. A Mac terminal sends this name in `TERM`.
The login script of the guest runs `tset`. Without an entry, `tset` prints "Type xterm-256color unknown".

`termcap/modern-terms.cap` adds one entry for each modern name. Each entry has `Co#256` and the 256-colour sequences.
Each entry uses `tc=xterm` for the other capabilities. The old `screen` entry in the guest is a plain ANSI terminal, so the new `screen-256color` entry does not use it.
`TERM` keeps its value. `tset` prints the second name of an entry, so each entry repeats its name.

As root, `install.sh` does these steps:

1. It reads the first name of each entry in `termcap/modern-terms.cap`.
2. It skips each name that `/etc/termcap` already has.
3. It copies `/etc/termcap` to `/etc/termcap.bak` (or `/etc/termcap.bak.<process id>`).
4. It appends the new entries to `/etc/termcap`.

A second run changes nothing.

## The cron job runner

The guest agent of the virtio services stops background child processes when a command ends.
Long jobs (for example a build of several hours) therefore run from cron.

1. Write the job to `/usr/local/var/pkg/job.sh`.
2. In the next minute, cron starts `runonce.sh`.
3. `runonce.sh` renames the job to `job.sh.running`, writes `job.lock` and runs the job with `sh`.
4. When the job ends, `runonce.sh` removes `job.lock`. A new `job.sh` can start.

The crontab line uses the NeXT format: five time fields, the user, then the command. A tab separates the time fields from the user:

```
* * * * *	root /bin/sh /usr/local/var/pkg/runonce.sh
```

## neofetch

`bin/neofetch` is [neofetch](https://github.com/dylanaraps/neofetch) 7.1.0 (MIT licence, Dylan Araps) with a patch for OPENSTEP 4.2.
`patches/neofetch-openstep.diff` holds the patch. Apply it to the 7.1.0 script with `patch`.

Install it in the guest as root. Do not use `mkdir -p` in the guest: it makes a directory named `-p`.

```
./guest put bin/neofetch /tmp/neofetch
./guest 'mv /tmp/neofetch /usr/local/bin/neofetch; chown root /usr/local/bin/neofetch; chmod 755 /usr/local/bin/neofetch'
```

Run `neofetch`. Use an ANSI terminal (StepTTY, telnet or ssh) for the colours.

What the patch changes:

- **OS detection.** The guest has no `uname`. `hostinfo` supplies the kernel version, the CPU and the memory. The OS name comes from `/usr/lib/NextStep/software_version`.
- **Fields.** OS, Host, Kernel, Uptime, Packages, Shell, Terminal, CPU and Memory. Memory used is the `vm_stat` active and wired pages (8192 bytes each).
- **Packages.** It counts the entries in `/usr/local/var/pkg/db/installed`. Only root can read this directory. For other users the line does not show.
- **Terminal.** It shows `$TERM_PROGRAM`, or `$TERM` if that is empty. A login shell without a tty has no `$TERM`.
- **Logo.** A plain cube in magenta, yellow and green. It has the name `openstep`.
- **Skipped fields.** Resolution, DE, WM, theme, icons, font and GPU. OPENSTEP has no source for them.
- **Guest bash.** The guest bash 3.2.57 has no `[[ =~ ]]` and no `< <(...)`. The parser stops at them, so the patch replaces each use.
- **Shebang.** `/usr/bin/env` does not exist. The first line is `#!/usr/local/bin/bash`.
- **mkdir.** The script calls `/usr/local/bin/mkdir -p` (GNU) on OPENSTEP.

A run takes less than one second in the guest.

## Notes on the OPENSTEP shell

- `/bin/sh` is an old Bourne shell. `install.sh` uses no shell functions, no `$(...)`, no `printf`, no `cut` and no `grep -q`.
- The guest `grep` does not support `\|`. Use `egrep 'a|b'`.

## Licence

MIT. See `LICENSE`.
