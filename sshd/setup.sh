#!/bin/sh
# sshd/setup.sh: set up the OpenSSH server (from openstep-pkg) in an OPENSTEP 4.2 guest.
# Run it IN the guest, as root:
#   sh setup.sh USER PUBKEY-FILE
# USER is the account for key login (for example me). PUBKEY-FILE is a public key file
# (for example a copy of the Mac's ~/.ssh/id_rsa.pub). Never give it a private key.
#
# Each step checks first and does nothing if it is already done. Before the script changes
# a file, it copies the file to FILE.bak (or FILE.bak.<process id> if FILE.bak exists).
# It does not start sshd. OPENSTEP /bin/sh is an old Bourne shell: this script uses no
# functions, no $(...), no printf, no cut, no grep -q and no mkdir -p.

user=$1
key=$2
if [ -z "$user" ] || [ -z "$key" ]; then
  echo "usage: sh setup.sh USER PUBKEY-FILE"
  exit 64
fi
if [ "`whoami`" != root ]; then
  echo "setup.sh: run as root"
  exit 1
fi
sshd=/usr/local/sbin/sshd
keygen=/usr/local/bin/ssh-keygen
conf=/usr/local/etc/sshd_config
if [ ! -x $sshd ] || [ ! -x $keygen ] || [ ! -f $conf ]; then
  echo "setup.sh: OpenSSH is not installed (build it with openstep-pkg: pkg install openssh)"
  exit 1
fi
if [ ! -f "$key" ]; then
  echo "setup.sh: no key file $key"
  exit 1
fi
if egrep 'PRIVATE KEY' "$key" >/dev/null 2>&1; then
  echo "setup.sh: $key is a private key; give the .pub file"
  exit 1
fi
if egrep '^(ssh-|ecdsa-)' "$key" >/dev/null 2>&1; then :; else
  echo "setup.sh: $key does not look like an OpenSSH public key"
  exit 1
fi
home=`niutil -readprop . /users/$user home 2>/dev/null`
if [ -z "$home" ] || [ ! -d "$home" ]; then
  echo "setup.sh: no NetInfo user $user with a home directory"
  exit 1
fi

# 1. Host keys. ssh-keygen -A makes only the keys that are missing.
$keygen -A || exit 1
echo "ok: host keys in /usr/local/etc"

# 2. Privilege separation directory.
[ -d /var/empty ] || mkdir /var/empty || exit 1
chown root /var/empty
chmod 755 /var/empty
echo "ok: /var/empty"

# 3. NetInfo group and user sshd (gid and uid 67). Check that 67 is free before creating.
if niutil -read . /groups/sshd >/dev/null 2>&1; then
  echo "ok: group sshd exists (gid `niutil -readprop . /groups/sshd gid`)"
else
  if nidump group . | egrep '^[^:]*:[^:]*:67:' >/dev/null; then
    echo "setup.sh: gid 67 is in use by another group; create group sshd by hand"
    exit 1
  fi
  nidump -r /groups . > /private/sshd-setup-groups.nidump.$$
  niutil -create . /groups/sshd || exit 1
  niutil -createprop . /groups/sshd passwd '*'
  niutil -createprop . /groups/sshd gid 67
  niutil -createprop . /groups/sshd users sshd
  echo "created: group sshd (gid 67); old groups in /private/sshd-setup-groups.nidump.$$"
fi
if niutil -read . /users/sshd >/dev/null 2>&1; then
  echo "ok: user sshd exists (uid `niutil -readprop . /users/sshd uid`)"
else
  if nidump passwd . | egrep '^[^:]*:[^:]*:67:' >/dev/null; then
    echo "setup.sh: uid 67 is in use by another user; create user sshd by hand"
    exit 1
  fi
  nidump -r /users . > /private/sshd-setup-users.nidump.$$
  niutil -create . /users/sshd || exit 1
  niutil -createprop . /users/sshd passwd '*'
  niutil -createprop . /users/sshd uid 67
  niutil -createprop . /users/sshd gid 67
  niutil -createprop . /users/sshd realname 'sshd privsep'
  niutil -createprop . /users/sshd home /var/empty
  niutil -createprop . /users/sshd shell /bin/false
  echo "created: user sshd (uid 67); old users in /private/sshd-setup-users.nidump.$$"
fi

# 4. PATH for every session (a command without a tty does not read the shell setup).
#    /usr/local/bin and /usr/local/sbin first, then the PATH of the default .profile.
if egrep '^SetEnv PATH=' $conf >/dev/null; then
  echo "ok: $conf already has SetEnv PATH"
else
  b=$conf.bak; [ -f $b ] && b=$conf.bak.$$
  cp -p $conf $b || exit 1
  echo "SetEnv PATH=/usr/local/bin:/usr/local/sbin:/usr/ucb:/bin:/usr/bin:/usr/sybase/bin:$home/Apps:/LocalApps:/NextApps:/NextAdmin:/NextDeveloper/Demos" >> $conf
  echo "changed: $conf (backup $b)"
fi
$sshd -t || { echo "setup.sh: sshd -t fails; check $conf"; exit 1; }

# 5. Start sshd at boot, after sshd -t passes.
if egrep '/usr/local/sbin/sshd -t' /etc/rc.local >/dev/null; then
  echo "ok: /etc/rc.local already starts sshd"
else
  b=/etc/rc.local.bak; [ -f $b ] && b=/etc/rc.local.bak.$$
  cp -p /etc/rc.local $b || exit 1
  cat >> /etc/rc.local <<'RC'
# BEGIN OPENSSH
# Start OpenSSH after the standard network services.
if [ -x /usr/local/sbin/sshd ]; then
    if /usr/local/sbin/sshd -t; then
        /usr/local/sbin/sshd
    fi
fi
# END OPENSSH
RC
  echo "changed: /etc/rc.local (backup $b)"
fi

# 6. sshd refuses keys when the home directory is group or world writable.
chmod 755 "$home"
echo "ok: $home is mode 755"

# 7. authorized_keys.
ssh=$home/.ssh
auth=$ssh/authorized_keys
[ -d "$ssh" ] || mkdir "$ssh" || exit 1
chown $user "$ssh"
chmod 700 "$ssh"
k=`sed -n 1p "$key"`
found=
if [ -f "$auth" ]; then
  found=`while read l; do [ "$l" = "$k" ] && echo yes; done < "$auth"`
fi
if [ -n "$found" ]; then
  echo "ok: the key is already in $auth"
else
  if [ -f "$auth" ]; then
    b=$auth.bak; [ -f "$b" ] && b=$auth.bak.$$
    cp -p "$auth" "$b" || exit 1
    echo "backup: $b"
  fi
  echo "$k" >> "$auth"
  echo "changed: $auth"
fi
chown $user "$auth"
chmod 600 "$auth"

echo
echo "Done. Start sshd now with /usr/local/sbin/sshd, or reboot."
echo "From the Mac: ssh -p 2223 $user@127.0.0.1"
