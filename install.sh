#!/bin/sh
# install.sh: install these files in an OPENSTEP 4.2 guest. Run it IN the guest, from this directory.
#   sh install.sh [HOME-DIRECTORY]     (default: $HOME)
# As root it also installs the cron job runner in /usr/local/var/pkg and /usr/lib/crontab.
# As root it also adds termcap entries for modern terminals to /etc/termcap.
# Old files are copied to NAME.bak (or NAME.bak.<process id> if NAME.bak exists) before overwrite.
# OPENSTEP /bin/sh is an old Bourne shell. This script uses no functions, no $(...),
# no printf, no cut and no grep -q.

dst=${1:-$HOME}
if [ -z "$dst" ] || [ ! -d "$dst" ]; then
  echo "install.sh: no home directory: $dst"
  exit 1
fi

root=no
[ -w /usr/lib/crontab ] && root=yes

# List of SOURCE TARGET MODE.
set -- .bashrc "$dst/.bashrc" 644 .bash_profile "$dst/.bash_profile" 644
if [ $root = yes ]; then
  # OPENSTEP mkdir has no -p.
  for d in /usr/local /usr/local/var /usr/local/var/pkg; do
    [ -d $d ] || mkdir $d || exit 1
  done
  set -- "$@" pkg/runonce.sh /usr/local/var/pkg/runonce.sh 755
fi

while [ $# -gt 0 ]; do
  s=$1; t=$2; m=$3
  shift; shift; shift
  if [ -f "$t" ] && cmp "$s" "$t" >/dev/null 2>&1; then
    echo "same: $t"
  else
    if [ -f "$t" ]; then
      b="$t.bak"
      [ -f "$b" ] && b="$t.bak.$$"
      cp -p "$t" "$b" || exit 1
      echo "backup: $b"
    fi
    cp "$s" "$t" || exit 1
    chmod $m "$t"
    echo "installed: $t"
  fi
done

if [ $root = no ]; then
  echo "not root: skipped the cron job runner"
  exit 0
fi

if grep runonce.sh /usr/lib/crontab >/dev/null 2>&1; then
  echo "same: /usr/lib/crontab already runs runonce.sh"
else
  b=/usr/lib/crontab.bak
  [ -f $b ] && b=/usr/lib/crontab.bak.$$
  cp -p /usr/lib/crontab $b || exit 1
  echo "backup: $b"
  cat pkg/crontab.line >> /usr/lib/crontab
  echo "installed: runonce.sh line in /usr/lib/crontab"
fi

# Termcap entries for modern terminal names (xterm-256color and others).
# Each entry in termcap/modern-terms.cap starts a line with its first name.
# install.sh adds an entry only when /etc/termcap has no entry with that name.
tmp=/tmp/modern-terms.$$
: > $tmp
for n in `sed -e '/^#/d' -e 's/[|:].*//' termcap/modern-terms.cap`; do
  if egrep "^([^:]*\|)?$n[|:]" /etc/termcap >/dev/null 2>&1; then
    echo "same: termcap entry $n exists"
  else
    egrep "^$n[|:]" termcap/modern-terms.cap >> $tmp
    echo "new: termcap entry $n"
  fi
done
if [ -s $tmp ]; then
  b=/etc/termcap.bak
  [ -f $b ] && b=/etc/termcap.bak.$$
  cp -p /etc/termcap $b || exit 1
  echo "backup: $b"
  cat $tmp >> /etc/termcap
  echo "installed: termcap entries in /etc/termcap"
fi
rm -f $tmp
