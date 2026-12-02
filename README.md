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
| `.bashrc` | Puts `/usr/local/bin` in `PATH`. Sets a two-line colour prompt: exit code, user, host, directory, time. |
| `.bash_profile` | Login bash: reads `.profile`, then `.bashrc`. |
| `pkg/runonce.sh` | Cron job runner. It runs `/usr/local/var/pkg/job.sh` one time. |
| `pkg/crontab.line` | The `/usr/lib/crontab` line that starts `runonce.sh` each minute as root. |
| `pkg/jobs/bash.sh`, `pkg/jobs/openssh.sh` | Example jobs: build bash or OpenSSH with [openstep-pkg](https://github.com/turbolent/openstep-pkg). |
| `sshd/setup.sh` | Sets up the OpenSSH server in the guest (host keys, `sshd` user, boot start, key login). See `sshd/README.md`. |
| `termcap/modern-terms.cap` | Termcap entries for modern terminal names, for example `xterm-256color`, `screen-256color`, `tmux-256color` and `xterm-kitty`. |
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
As root, it also adds the termcap entries (see below).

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

## Notes on the OPENSTEP shell

- `/bin/sh` is an old Bourne shell. `install.sh` uses no shell functions, no `$(...)`, no `printf`, no `cut` and no `grep -q`.
- The guest `grep` does not support `\|`. Use `egrep 'a|b'`.

## Licence

MIT. See `LICENSE`.
