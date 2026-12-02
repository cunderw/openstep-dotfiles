# sshd: OpenSSH server setup for the guest

`setup.sh` sets up the OpenSSH server in an OPENSTEP 4.2 guest after you build it with openstep-pkg.
Tested with OpenSSH 7.9p1 from [openstep-pkg](https://github.com/cunderw/openstep-pkg).

## Before you start

1. Build OpenSSH in the guest: `pkg install openssh` in openstep-pkg. `../pkg/jobs/openssh.sh` does this as a cron job.
2. Copy your public key into the guest, for example from the Mac:
   `openstep-qemu-env/guest put ~/.ssh/id_rsa.pub /tmp/mac.pub`.
   Give the guest only the public key (`.pub`). Never copy a private key.

## Run

In the guest, as root:

```sh
sh setup.sh me /tmp/mac.pub
```

The script does these steps. Each step checks first and does nothing if it is already done.

1. It makes the missing host keys (`ssh-keygen -A`) in `/usr/local/etc`.
2. It makes `/var/empty` (owner root, mode 755).
3. It makes the NetInfo group and user `sshd` (gid and uid 67, home `/var/empty`, shell `/bin/false`).
   It stops if another group or user already has the number 67.
4. It adds `SetEnv PATH=...` to `/usr/local/etc/sshd_config`: `/usr/local/bin`, `/usr/local/sbin`, then the
   PATH of the default `.profile` (with `HOME/Apps` for the user you give). A command without a tty then finds `/usr/ucb/head` and the tools in `/usr/local/bin`.
5. It adds a block to `/etc/rc.local` that starts sshd at boot after `sshd -t` passes.
6. It sets the home directory to mode 755. sshd refuses the key ("bad ownership or modes") when the home directory is group or world writable.
7. It adds the key to `HOME/.ssh/authorized_keys` (directory mode 700, file mode 600).

Before it changes `sshd_config`, `rc.local` or `authorized_keys`, it copies the file to `FILE.bak`
(or `FILE.bak.<process id>` if `FILE.bak` exists). Before it changes NetInfo, it writes a dump to `/private/sshd-setup-*.nidump.*`.
The script does not start sshd. Start it with `/usr/local/sbin/sshd`, or reboot.

## Use

- From the Mac: `ssh -p 2223 me@127.0.0.1`. openstep-qemu-env forwards Mac port 2223 (on 127.0.0.1 only) to guest port 22.
- sshd accepts key login only. It rejects empty passwords.
- sshd writes no log lines on OPENSTEP. To debug, stop sshd and run `/usr/local/sbin/sshd -d -e`. It serves one connection.
- OPENSTEP has no `uname`. Use `hostinfo`.
