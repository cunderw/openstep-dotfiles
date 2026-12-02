#!/bin/sh
# /LocalApps/Emacs.app/bin/emacs: wrapper written by install-to-guest.sh.
# The emacs dump (unexec) crashes on OPENSTEP 4.2 under QEMU, so this runs the undumped temacs.
# temacs must start in its bin folder (it finds ../etc/DOC from there).
# The wrapper then sets default-directory back to the caller's folder.
d=`pwd`
first=
case "$1" in -batch|--batch|-nw|--no-windows|-t) first=$1; shift;; esac
cd /LocalApps/Emacs.app/bin || exit 1
exec ./temacs $first -l loadup -eval "(setq default-directory \"$d/\")" "$@"
