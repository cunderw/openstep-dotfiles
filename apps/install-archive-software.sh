#!/bin/bash
# install-to-guest.sh: install the archive software that passed the trial into an OPENSTEP 4.2 guest.
#
# Usage: install-to-guest.sh GUEST VM [ITEM...]
#   GUEST  path of the guest control script (for example openstep-qemu-env/guest).
#   VM     build VM name for "guest -vm VM", or "-" for the default (user's) VM.
#   ITEM   one or more of: sb16 x11 python perl cvs rcs classdump mpegplay doom samples
#          (the items that worked in the trial; the default) and the opt-in items
#          xs3mod omniweb movie create emacs resound omnipdf theshelf
#          traveler granulator tree3d rsynth eval cedarword launchbar hextris chronographer
#          owplugins taskmaster imageagent superdraw dotfiles cultureshock calliope irc
#          (see archive-software.md for their limits).
#
# Environment:
#   STAGING  folder with the downloads, one subfolder per item (default: the folder of this script).
#            The list "ITEM URL" of the downloads is in archive-software-urls.txt (repo) or urls.txt (staging).
#   FORCE=1  install again even if the item is already there.
#   APPDIR   guest folder for the .app items (default /LocalApps). With another folder, the script
#            also puts a symbolic link /LocalApps/NAME.app -> APPDIR/NAME.app, so Workspace finds the app.
#   X11DIR   guest folder that gets X11R6.3 (default /usr). With another folder, the script links
#            /usr/X11R6.3 and /usr/X11R6 to it (Xnext needs /usr/X11R6.3).
#   GUEST_TMP  guest work folder for the archive copies (default /private/tmp/sw).
#   DICTDIR  guest folder for the rsynth dictionary database (default /usr/local/lib/dict). With another
#            folder, the script links /usr/local/lib/dict to it (say looks in /usr/local/lib/dict).
#   Example for a small root disk: APPDIR=/LocalDisk/Apps X11DIR=/LocalDisk GUEST_TMP=/LocalDisk/tmp-sw
#                                  DICTDIR=/LocalDisk/lib/dict
#
# The script copies each archive to GUEST_TMP in the guest, then unpacks it there with
# gunzip, uncompress and gnutar. It never runs code from an archive on the Mac.
# The Emacs post_install step (dump and links) runs in the guest.
# Run it only when the guest is idle. sb16 needs a guest reboot to load the driver.
set -u
GUEST=${1:?guest control path missing}
VM=${2:?VM name missing (use - for the default VM)}
shift 2
STAGING=${STAGING:-$(cd "$(dirname "$0")" && pwd)}
FORCE=${FORCE:-0}
APPDIR=${APPDIR:-/LocalApps}
X11DIR=${X11DIR:-/usr}
DICTDIR=${DICTDIR:-/usr/local/lib/dict}
export GUEST_TIMEOUT=${GUEST_TIMEOUT:-1800}
ALL="sb16 x11 python perl cvs rcs classdump mpegplay doom samples"
ITEMS=${*:-$ALL}

g() { # g CMD: run CMD in the guest; retry while another client holds the socket.
  local n out
  for n in 1 2 3 4 5 6 7 8; do
    if [ "$VM" = - ]; then out=$("$GUEST" "$1" 2>&1); else out=$("$GUEST" -vm "$VM" "$1" 2>&1); fi
    case "$out" in *ConnectionRefused*|*"synchronization failed"*) perl -e 'select(undef,undef,undef,15)';; *) echo "$out"; return 0;; esac
  done
  echo "$out"; return 1
}
gput() { # gput LOCAL GUESTPATH
  local n out
  for n in 1 2 3 4 5 6 7 8; do
    if [ "$VM" = - ]; then out=$("$GUEST" put "$1" "$2" 2>&1); else out=$("$GUEST" -vm "$VM" put "$1" "$2" 2>&1); fi
    case "$out" in *ConnectionRefused*|*"synchronization failed"*) perl -e 'select(undef,undef,undef,15)';; *) return 0;; esac
  done
  echo "$out" >&2; return 1
}

T=${GUEST_TMP:-/private/tmp/sw}
# put ITEM FILE: copy STAGING/ITEM/FILE to the guest unless a file of the same size is there.
put() {
  local f="$STAGING/$1/$2" size have
  [ -f "$f" ] || { echo "missing $f" >&2; return 1; }
  size=$(wc -c < "$f" | tr -d ' ')
  have=$(g "wc -c < $T/$2 2>/dev/null" | tr -d ' ')
  [ "$have" = "$size" ] && return 0
  gput "$f" "$T/$2"
}

# done_already ITEM MARKER: true (and a message) if MARKER exists in the guest and FORCE is not 1.
done_already() {
  [ "$FORCE" != 1 ] && g "ls -d '$2' 2>/dev/null" | grep -qx -- "$2" && echo "$1: already installed ($2)"
}

# step ITEM MARKER CMD: run CMD in the guest unless MARKER exists (or FORCE=1).
step() {
  local item=$1 marker=$2 cmd=$3
  done_already "$item" "$marker" && return 0
  echo "$item: installing"
  g "umask 022; PATH=/bin:/usr/bin:/usr/ucb:/usr/etc; cd $T && $cmd"
  if g "ls -d '$marker' 2>/dev/null" | grep -qx -- "$marker"; then echo "$item: done"; else echo "$item: FAILED (no $marker)"; fi
}

# applink APP: if APPDIR is not /LocalApps, link /LocalApps/APP to APPDIR/APP (never replace a real folder).
applink() {
  [ "$APPDIR" = /LocalApps ] && return 0
  step "$1-link" "/LocalApps/$1" "[ -d $APPDIR/$1 ] || exit 1; [ -d /LocalApps ] || { mkdir /LocalApps; chmod 755 /LocalApps; }; if [ -h /LocalApps/$1 ]; then rm /LocalApps/$1; fi; [ -d /LocalApps/$1 ] || ln -s $APPDIR/$1 /LocalApps/$1"
}

# app ITEM FILE APPNAME [SUBDIR [TAR]]: unpack a .tar.gz that holds an .app folder and move it to APPDIR.
# TAR is the guest tar program (default gnutar; some old archives need the NeXT /bin/tar).
app() {
  local item=$1 file=$2 app=$3 sub=${4:-.} tar=${5:-gnutar}
  if ! done_already "$item" "$APPDIR/$app"; then
    put "$item" "$file" || return 1
    step "$item" "$APPDIR/$app" "rm -rf $T/x.$item && mkdir $T/x.$item && cd $T/x.$item && gunzip -c $T/$file | $tar xpf - && rm -rf $APPDIR/$app && mv $sub/$app $APPDIR/ && chmod -R a+rX,go-w $APPDIR/$app && cd $T && rm -rf $T/x.$item"
  fi
  applink "$app"
}

# pkg ITEM FILE INNER DEST MARKER: unpack the payload of a NeXT .pkg (INNER is the path in FILE) into DEST.
pkg() {
  local item=$1 file=$2 inner=$3 dest=$4 marker=$5 un
  case "$inner" in *.gz) un="gunzip -c";; *) un="uncompress -c";; esac
  done_already "$item" "$marker" && return 0
  put "$item" "$file" || return 1
  step "$item" "$marker" "rm -rf $T/x.$item && mkdir $T/x.$item && cd $T/x.$item && gunzip -c $T/$file | gnutar xpf - && cd $dest && $un < $T/x.$item/$inner | gnutar xpf - && cd $T && rm -rf $T/x.$item"
}

g "/bin/mkdirs $T $APPDIR; chmod 700 $T; ls -d $APPDIR /usr/local/bin" >/dev/null

for item in $ITEMS; do
  case $item in
  sb16)
    # The SoundBlaster16 driver ships with OPENSTEP 4.2 in /usr/Devices. This step only activates it.
    # The QEMU VM needs: -device sb16,audiodev=...,iobase=0x220,irq=5,dma=1,dma16=5.
    step sb16 /usr/Devices/SoundBlaster16.config/Instance0.table \
      "cd /usr/Devices && S=System.config/Instance0.table && { [ -f \$S.pre-sb16 ] || cp -p \$S \$S.pre-sb16; } && if egrep 'Active Drivers.*SoundBlaster16' \$S >/dev/null; then :; else sed 's/^\"Active Drivers\" = \"\\(.*\\)\";/\"Active Drivers\" = \"\\1 SoundBlaster16\";/' \$S > $T/sys.table && cp $T/sys.table \$S; fi && chmod 644 \$S && cp SoundBlaster16.config/Default.table SoundBlaster16.config/Instance0.table && chmod 644 SoundBlaster16.config/Instance0.table && egrep 'Active Drivers' \$S && echo 'reboot the guest to load the driver'"
    ;;
  x11)
    # Xnext 3.03 (shareware, US\$20) and X11R6.3. The README names basic, lib and fonts plus the server.
    if ! done_already x11r63 $X11DIR/X11R6.3/bin/xterm; then
      for f in X11R6.3-basic.m.NIS.b.tgz X11R6.3-lib.m.NIS.b.tgz X11R6.3-fonts.m.d.tgz; do put x11r63 "$f" || continue 2; done
      step x11r63 $X11DIR/X11R6.3/bin/xterm \
        "cd $X11DIR && for f in X11R6.3-basic.m.NIS.b.tgz X11R6.3-lib.m.NIS.b.tgz X11R6.3-fonts.m.d.tgz; do gunzip -c $T/\$f | gnutar xpf -; done; chmod -R a+rX,go-w $X11DIR/X11R6.3"
    fi
    [ "$X11DIR" = /usr ] || step x11-link /usr/X11R6.3/bin/xterm \
      "for l in /usr/X11R6.3 /usr/X11R6; do if [ -h \$l ]; then rm \$l; fi; done; [ -d /usr/X11R6.3 ] || ln -s $X11DIR/X11R6.3 /usr/X11R6.3; [ -d /usr/X11R6 ] || ln -s X11R6.3 /usr/X11R6"
    app xnext Xnext-server.3.03.m.NIS.b.tar.gz Xnext.app
    ;;
  python)
    # Python.framework links to Gdbm.framework in /usr/local/gnu/Frameworks.
    done_already python /usr/local/bin/python && done_already gdbm /usr/local/gnu/Frameworks/Gdbm.framework && continue
    put gdbm gdbm.framework.b.NIS.tgz && put python python.14.m.NIS.b.tgz && put python python.14.framework.NIS.tgz || continue
    step gdbm /usr/local/gnu/Frameworks/Gdbm.framework \
      "/bin/mkdirs /usr/local/gnu/Frameworks; chmod 755 /usr/local/gnu /usr/local/gnu/Frameworks; cd /usr/local/gnu/Frameworks && gunzip -c $T/gdbm.framework.b.NIS.tgz | gnutar xpf - && chmod -R a+rX,go-w Gdbm.framework"
    step python /usr/local/bin/python \
      "/bin/mkdirs /LocalLibrary/Frameworks; chmod 755 /LocalLibrary /LocalLibrary/Frameworks; cd /LocalLibrary/Frameworks && gunzip -c $T/python.14.framework.NIS.tgz | gnutar xpf - && chmod -R a+rX,go-w Python.framework && cd /usr/local && gunzip -c $T/python.14.m.NIS.b.tgz | gnutar xpf - && chmod 755 /usr/local/bin/python"
    ;;
  perl)
    pkg perl perl.5.004_04.NIHS.bd.pkg.tar.gz perl.pkg/perl.tar.gz /usr/local /usr/local/bin/perl
    ;;
  cvs)
    pkg cvs cvs.1.9.NIHS.b.tar.gz cvs.pkg/cvs.tar.gz /usr/local /usr/local/bin/cvs
    ;;
  rcs)
    pkg rcs rcs.5.7.NIHS.b.pkg.tar.gz rcs.pkg/rcs.tar.gz /usr/local /usr/local/bin/rcs
    ;;
  emacs)
    # Opt-in. Always in /LocalApps (the package and the wrapper use that path). The package post_install dumps the native binary and links /usr/local/bin/emacs.
    # On OPENSTEP 4.2 under QEMU the dump (unexec) crashes with a memory fault. If no bin/emacs
    # exists after the dump, the step writes a wrapper that runs the undumped temacs.
    # With the wrapper, "emacs -batch" works. The Emacs.app window does not open.
    done_already emacs /LocalApps/Emacs.app/bin/emacs && continue
    W="$STAGING/emacs/emacs-wrapper.sh"; [ -f "$W" ] || W="$(dirname "$0")/emacs-wrapper.sh"
    put emacs Emacs_for_NeXTstep.4.20a1.NIHS.b.tar.gz && gput "$W" "$T/emacs-wrapper.sh" || continue
    step emacs /LocalApps/Emacs.app/bin/emacs \
      "rm -rf $T/x.emacs && mkdir $T/x.emacs && cd $T/x.emacs && gunzip -c $T/Emacs_for_NeXTstep.4.20a1.NIHS.b.tar.gz | gnutar xpf - && rm -rf /LocalApps/Emacs.app && cd /LocalApps && uncompress -c < $T/x.emacs/Emacs_for_NeXTstep.pkg/Emacs_for_NeXTstep.tar.Z | gnutar xpf - && sh $T/x.emacs/Emacs_for_NeXTstep.pkg/Emacs_for_NeXTstep.post_install $T/x.emacs/Emacs_for_NeXTstep.pkg /LocalApps > $T/emacs-post.log 2>&1; E=/LocalApps/Emacs.app/bin; rm -f \$E/emacs-temp; if [ ! -s \$E/emacs ]; then cp $T/emacs-wrapper.sh \$E/emacs && chmod 755 \$E/emacs && echo 'emacs: dump failed, wrapper written'; fi; chmod -R a+rX,go-w /LocalApps/Emacs.app; tail -3 $T/emacs-post.log; cd $T && rm -rf $T/x.emacs"
    ;;
  classdump)
    done_already classdump /usr/local/bin/class-dump && continue
    put classdump class-dump.2.1.1.m.NIS.bs.tgz || continue
    step classdump /usr/local/bin/class-dump \
      "rm -rf $T/x.cd && mkdir $T/x.cd && cd $T/x.cd && gunzip -c $T/class-dump.2.1.1.m.NIS.bs.tgz | gnutar xpf - && cp class-dump.2.1.1/class-dump /usr/local/bin/class-dump && chmod 755 /usr/local/bin/class-dump && cd $T && rm -rf $T/x.cd"
    ;;
  omniweb)  app omniweb OmniWeb-3.1rc2a-OSM-NIS.gnutar.gz OmniWeb.app ;;
  xs3mod)   app xs3mod XS3mod.1.1.NI.b.tar.gz XS3mod.app XS3mod.1.1.NI.b ;;
  mpegplay) app mpegplay MPEGPlay.2.6.NIHS.b.tar.gz MPEG_Play.app ;;
  movie)    app movie Movie.3.0.NIHS.bs.tar.gz Movie.app Movie3.0 ;;
  samples)
    # Sample files for a quick test: the MPEG-1 clips from the Movie archive.
    # The XM sample anne-sop.xm comes with XS3mod (in XS3mod.app).
    done_already samples /usr/local/share/sw-samples/hula_small.mpg ||
    { put movie Movie.3.0.NIHS.bs.tar.gz && step samples /usr/local/share/sw-samples/hula_small.mpg \
      "/bin/mkdirs /usr/local/share/sw-samples; chmod 755 /usr/local/share /usr/local/share/sw-samples; cd /usr/local/share/sw-samples && gunzip -c $T/Movie.3.0.NIHS.bs.tar.gz | gnutar xf - Movie3.0/hula_small.mpg Movie3.0/objects.mpeg && mv Movie3.0/* . && rmdir Movie3.0 && chmod 644 *"; }
    ;;
  doom)     app doom NeXTdoom1_2.tar.gz Doom.app Doom1_2_FAT ;;
  create)
    # Commercial (Stone Design). Without a licence it runs as a demo.
    pkg create Create.5.2.1.m.NIS.b.tar.gz Create.5.2.1.m.NIS.b/Create.pkg/Create.tar.Z $APPDIR $APPDIR/Create.app
    g "chmod -R a+rX,go-w $APPDIR/Create.app" >/dev/null
    applink Create.app
    ;;
  resound)
    # In the trial Resound stopped with a bus error at launch until item sb16 was installed and the guest rebooted.
    # It loads its effect modules (*.rmod) from /LocalLibrary/Resound (README).
    app resound Resound.2.5.NIHS.b.tar.gz Resound.app Resound.2.5
    done_already resound-modules /LocalLibrary/Resound/Zero.rmod ||
    { put resound Resound.2.5.NIHS.b.tar.gz && step resound-modules /LocalLibrary/Resound/Zero.rmod \
      "/bin/mkdirs /LocalLibrary/Resound; chmod 755 /LocalLibrary /LocalLibrary/Resound; cd /LocalLibrary/Resound && gunzip -c $T/Resound.2.5.NIHS.b.tar.gz | gnutar xf - Resound.2.5/Modules && mv Resound.2.5/Modules/*.rmod . && rm -rf Resound.2.5 && chmod -R a+rX,go-w /LocalLibrary/Resound"; }
    ;;
  omnipdf)
    # The package payloads use the NeXT Installer tar format. Only installer_bigtar reads it.
    # OmniPDF links to the Omni frameworks 1998G in /LocalLibrary/Frameworks (OmniFrameworks 1998G2 package).
    if ! done_already omnifw /LocalLibrary/Frameworks/OmniFoundation.framework/Versions/1998G; then
      put omnifw OmniFrameworks-1998G2-OSM-NIS.pkg.tar.gz || continue
      step omnifw /LocalLibrary/Frameworks/OmniFoundation.framework/Versions/1998G \
        "/bin/mkdirs /LocalLibrary/Frameworks; chmod 755 /LocalLibrary /LocalLibrary/Frameworks; rm -rf $T/x.omnifw && mkdir $T/x.omnifw && cd $T/x.omnifw && gunzip -c $T/OmniFrameworks-1998G2-OSM-NIS.pkg.tar.gz | gnutar xpf - && uncompress -c < OmniFrameworks.pkg/OmniFrameworks.tar.Z > f.tar && cd /LocalLibrary/Frameworks && /NextAdmin/Installer.app/installer_bigtar -xpf $T/x.omnifw/f.tar && chmod -R a+rX,go-w /LocalLibrary/Frameworks/O* && cd $T && rm -rf $T/x.omnifw"
    fi
    if ! done_already omnipdf "$APPDIR/OmniPDF.app"; then
      put omnipdf OmniPDF-3.0b4b-OSM-NIS.pkg.tar.gz || continue
      step omnipdf "$APPDIR/OmniPDF.app" \
        "rm -rf $T/x.omnipdf && mkdir $T/x.omnipdf && cd $T/x.omnipdf && gunzip -c $T/OmniPDF-3.0b4b-OSM-NIS.pkg.tar.gz | gnutar xpf - && uncompress -c < OmniPDF.pkg/OmniPDF.tar.Z > o.tar && cd $APPDIR && rm -rf OmniPDF.app && /NextAdmin/Installer.app/installer_bigtar -xpf $T/x.omnipdf/o.tar && chmod -R a+rX,go-w $APPDIR/OmniPDF.app && cd $T && rm -rf $T/x.omnipdf"
    fi
    applink OmniPDF.app
    ;;
  theshelf)
    # GUEST_TMP and /LocalLibrary can be on different disks, and mv cannot move a folder across disks: copy with gnutar.
    # TheShelf needs MiscKit 2.0.5 (MiscFoundation, MiscSupport, MiscAppKit) in /LocalLibrary/Frameworks.
    if ! done_already misckit /LocalLibrary/Frameworks/MiscAppKit.framework; then
      put misckit MiscKit.2.0.5.m.NIS.b.tgz || continue
      step misckit /LocalLibrary/Frameworks/MiscAppKit.framework \
        "/bin/mkdirs /LocalLibrary/Frameworks; chmod 755 /LocalLibrary /LocalLibrary/Frameworks; rm -rf $T/x.misc && mkdir $T/x.misc && cd $T/x.misc && gunzip -c $T/MiscKit.2.0.5.m.NIS.b.tgz | gnutar xpf - && cd MiscKit.2.0.5.m.NIS.b && for f in MiscFoundation MiscSupport MiscAppKit; do rm -rf /LocalLibrary/Frameworks/\$f.framework; gnutar cf - \$f.framework | (cd /LocalLibrary/Frameworks && gnutar xpf -) && chmod -R a+rX,go-w /LocalLibrary/Frameworks/\$f.framework; done; cd $T && rm -rf $T/x.misc"
    fi
    # Two shelf bundles also link IconKit 4.2.1 in /LocalLibrary/Frameworks.
    if ! done_already iconkit /LocalLibrary/Frameworks/IconKit.framework; then
      put iconkit IconKit.4.2.1.m.NIS.b.tgz || continue
      step iconkit /LocalLibrary/Frameworks/IconKit.framework \
        "rm -rf $T/x.ik && mkdir $T/x.ik && cd $T/x.ik && gunzip -c $T/IconKit.4.2.1.m.NIS.b.tgz | gnutar xpf - && cd IconKit.4.2.1.m.NIS.b && gnutar cf - IconKit.framework | (cd /LocalLibrary/Frameworks && gnutar xpf -) && chmod -R a+rX,go-w /LocalLibrary/Frameworks/IconKit.framework && cd $T && rm -rf $T/x.ik"
    fi
    app theshelf TheShelf.0.3.3a.m.NIS.bd.tgz TheShelf.app TheShelf.0.3.3a.m.NIS.bd
    ;;
  traveler)
    # The .gnutar.gz holds one file, "Traveler", which is a tar archive of Traveler.app.
    if ! done_already traveler "$APPDIR/Traveler.app"; then
      put traveler Traveler.1.2.NI.b.gnutar.gz || continue
      step traveler "$APPDIR/Traveler.app" \
        "rm -rf $T/x.traveler && mkdir $T/x.traveler && cd $T/x.traveler && gunzip -c $T/Traveler.1.2.NI.b.gnutar.gz | gnutar xpf - && gnutar xpf Traveler && rm -rf $APPDIR/Traveler.app && mv Traveler.app $APPDIR/ && chmod -R a+rX,go-w $APPDIR/Traveler.app && cd $T && rm -rf $T/x.traveler"
    fi
    applink Traveler.app
    ;;
  eval)
    # gnutar skips every entry of this archive without an error; the NeXT /bin/tar reads it.
    # In the trial its services registered after a new login, but evaluation gave no output.
    app eval Eval.NIHS.bs.tar.gz Eval.app Eval /bin/tar ;;
  granulator) app granulator Granulator.1.3.I.b.tar.gz Granulator.app ;;
  tree3d)     app tree3d Tree3D.3.1.NIHSA.bs.tar.gz Tree3D.app Tree3D_3.1 ;;
  rsynth)
    # say, mkdictdb and dlookup link gdbm statically (only libsys_s), so no Gdbm.framework is needed.
    # The dictionary database aDict.db is built in the guest from cmudict.0.4 (CMU, unrestricted use).
    # bDict.db (the default of say) is a link to aDict.db, because the British "beep" dictionary is not installed.
    if ! done_already rsynth /usr/local/bin/say; then
      put rsynth rsynth.2.0.NIHS.b.tar.gz || continue
      step rsynth /usr/local/bin/say \
        "/bin/mkdirs /usr/local/bin; rm -rf $T/x.rsynth && mkdir $T/x.rsynth && cd $T/x.rsynth && gunzip -c $T/rsynth.2.0.NIHS.b.tar.gz | gnutar xpf - && for f in say mkdictdb dlookup; do cp rsynth-2.0/\$f /usr/local/bin/\$f && chmod 755 /usr/local/bin/\$f; done; cd $T && rm -rf $T/x.rsynth"
    fi
    if ! done_already cmudict "$DICTDIR/aDict.db"; then
      put cmudict rsynth-addon-cmudict.tar.gz || continue
      step cmudict "$DICTDIR/aDict.db" \
        "/bin/mkdirs $DICTDIR; chmod 755 $DICTDIR; rm -rf $T/x.cmudict && mkdir $T/x.cmudict && cd $T/x.cmudict && gunzip -c $T/rsynth-addon-cmudict.tar.gz | gnutar xpf - cmudict/cmudict.0.4.Z && uncompress cmudict/cmudict.0.4.Z && rm -f $DICTDIR/aDict.db && /usr/local/bin/mkdictdb cmudict/cmudict.0.4 $DICTDIR/aDict.db > mkdictdb.log 2>&1; [ -s $DICTDIR/aDict.db ] && chmod 644 $DICTDIR/aDict.db && cd $DICTDIR && rm -f bDict.db && ln -s aDict.db bDict.db && cd $T && rm -rf $T/x.cmudict"
    fi
    if [ "$DICTDIR" != /usr/local/lib/dict ]; then
      step dict-link /usr/local/lib/dict \
        "/bin/mkdirs /usr/local/lib; if [ -h /usr/local/lib/dict ]; then rm /usr/local/lib/dict; fi; [ -d /usr/local/lib/dict ] || ln -s $DICTDIR /usr/local/lib/dict"
    fi
    ;;
  cedarword)
    # The package payload uses the NeXT Installer tar format (entries CedarWord.app/...). Only installer_bigtar reads it.
    # Unpack in GUEST_TMP, then copy with gnutar (GUEST_TMP and APPDIR can be on different disks).
    if ! done_already cedarword "$APPDIR/CedarWord.app"; then
      put cedarword CedarWord.1.1.NIHS.b.tar.gz || continue
      step cedarword "$APPDIR/CedarWord.app" \
        "rm -rf $T/x.cedar && mkdir $T/x.cedar && cd $T/x.cedar && gunzip -c $T/CedarWord.1.1.NIHS.b.tar.gz | gnutar xpf - && uncompress -c < CedarWord_v1.1/CedarWord.pkg/CedarWord.tar.Z > c.tar && mkdir out && cd out && /NextAdmin/Installer.app/installer_bigtar -xpf ../c.tar && rm -rf $APPDIR/CedarWord.app && gnutar cf - CedarWord.app | (cd $APPDIR && gnutar xpf -) && chmod -R a+rX,go-w $APPDIR/CedarWord.app && cd $T && rm -rf $T/x.cedar"
    fi
    applink CedarWord.app
    ;;
  launchbar) app launchbar LaunchBar.1.10.NIHS.b.tar.gz LaunchBar.app ;;
  irc)       app irc IRC.0.5.NIHS.bs.tar.gz IRC.app IRC ;;  # IRC.app 0.5J (NeXT IRC client, GPL); only IRC.app, not the source
  hextris)   app hextris Hextris.0.1.m.NIS.b.tar.gz Hextris.app Hextris ;;
  chronographer)
    # Package payload (normal tar, entries ./Chronographer.app/...). The package post_install only deletes
    # three files that 1.20 no longer needs; the step does the same.
    if ! done_already chronographer "$APPDIR/Chronographer.app"; then
      put chronographer Chronographer.1.20.NIHS.b.tar.gz || continue
      step chronographer "$APPDIR/Chronographer.app" \
        "rm -rf $T/x.chrono && mkdir $T/x.chrono && cd $T/x.chrono && gunzip -c $T/Chronographer.1.20.NIHS.b.tar.gz | gnutar xpf - && mkdir out && cd out && uncompress -c < ../Chronographer.pkg/Chronographer.tar.Z | gnutar xpf - && rm -rf Chronographer.app/English.lproj/app.strings Chronographer.app/mug96x96.tiff Chronographer.app/MiscClockStuff.tiff && rm -rf $APPDIR/Chronographer.app && gnutar cf - Chronographer.app | (cd $APPDIR && gnutar xpf -) && chmod -R a+rX,go-w $APPDIR/Chronographer.app && cd $T && rm -rf $T/x.chrono"
    fi
    applink Chronographer.app
    ;;
  owplugins)
    # OmniWeb plug-ins (JavaScript, Flash, QuickTime, telnet, OneTimeSetup) in /LocalLibrary/PlugIns.
    # OmniWeb 3.1 searches ~/Library/PlugIns, ..., /LocalLibrary/PlugIns, ..., then its own wrapper (Info-nextstep.plist).
    # The plug-ins link the Omni frameworks 1999C. The OmniWeb launcher puts OmniWeb.app/Resources/Frameworks
    # in DYLD_FRAMEWORK_PATH, so they resolve inside OmniWeb. Install item omniweb too.
    for f in JavaScript-OWPlugin-1999-07-20-OSM-NIS.gnutar.gz Flash-OWPlugin-19990621-OSM-NIS.gnutar.gz \
             QuickTime-OWPlugin-19990621-OSM-NIS.gnutar.gz telnet-OWPlugin-1999-10-21-OSM-NIS.gnutar.gz \
             OneTimeSetup-OWPlugin-1999-10-21-OSM-NIS.gnutar.gz; do
      n=${f%%-OWPlugin*}
      done_already "owplugin-$n" "/LocalLibrary/PlugIns/$n.plugin" && continue
      put owplugins "$f" || continue
      step "owplugin-$n" "/LocalLibrary/PlugIns/$n.plugin" \
        "/bin/mkdirs /LocalLibrary/PlugIns; chmod 755 /LocalLibrary /LocalLibrary/PlugIns; cd /LocalLibrary/PlugIns && rm -rf $n.plugin && gunzip -c $T/$f | gnutar xpf - && chmod -R a+rX,go-w $n.plugin"
    done
    ;;
  taskmaster)
    # Lighthouse package payload (NeXT Installer tar, entries TaskMaster.app/...). Only installer_bigtar reads it.
    # FilterServicer (MS Project import) is optional and not installed.
    if ! done_already taskmaster "$APPDIR/TaskMaster.app"; then
      put taskmaster TaskMaster.tar.Z || continue
      step taskmaster "$APPDIR/TaskMaster.app" \
        "rm -rf $T/x.tm && mkdir $T/x.tm && cd $T/x.tm && uncompress -c < $T/TaskMaster.tar.Z > t.tar && mkdir out && cd out && /NextAdmin/Installer.app/installer_bigtar -xpf ../t.tar && rm -rf $APPDIR/TaskMaster.app && gnutar cf - TaskMaster.app | (cd $APPDIR && gnutar xpf -) && chmod -R a+rX,go-w $APPDIR/TaskMaster.app && cd $T && rm -rf $T/x.tm"
    fi
    applink TaskMaster.app
    ;;
  imageagent)
    # Image Agent 1.2e is a service: ImageAgent.service goes into /LocalLibrary/Services (package default /LocalLibrary).
    # IA-IconList.app only registers the image file extensions. The NetShield licence package is NOT installed:
    # its post_install edits /etc/rc.local and /etc/inetd.conf, signals inetd and kills processes.
    if ! done_already imageagent /LocalLibrary/Services/ImageAgent.service; then
      put imageagent ImageAgent.1.2e.NI.b.tar.gz || continue
      step imageagent /LocalLibrary/Services/ImageAgent.service \
        "/bin/mkdirs /LocalLibrary/Services; chmod 755 /LocalLibrary /LocalLibrary/Services; rm -rf $T/x.ia && mkdir $T/x.ia && cd $T/x.ia && gunzip -c $T/ImageAgent.1.2e.NI.b.tar.gz | gnutar xpf - && mkdir out && cd out && uncompress -c < ../ImageAgent/IA.pkg/IA.tar.Z | gnutar xpf - && uncompress -c < ../ImageAgent/IA-IconList.pkg/IA-IconList.tar.Z | gnutar xpf - && rm -rf /LocalLibrary/Services/ImageAgent.service $APPDIR/IA-IconList.app && (cd Services && gnutar cf - ImageAgent.service) | (cd /LocalLibrary/Services && gnutar xpf -) && gnutar cf - IA-IconList.app | (cd $APPDIR && gnutar xpf -) && chmod -R a+rX,go-w /LocalLibrary/Services/ImageAgent.service $APPDIR/IA-IconList.app && cd $T && rm -rf $T/x.ia"
    fi
    applink IA-IconList.app
    ;;
  superdraw)
    # Package payload (normal tar, ./SuperDraw.app). The app holds an XNet licence server (installLicenseServer,
    # issd6, locald6); the script does not run it, because it edits /etc/rc.local and /etc/inetd.conf.
    if ! done_already superdraw "$APPDIR/SuperDraw.app"; then
      put superdraw SuperDraw.4.0.NIHS.b.tar.gz || continue
      step superdraw "$APPDIR/SuperDraw.app" \
        "rm -rf $T/x.sd && mkdir $T/x.sd && cd $T/x.sd && gunzip -c $T/SuperDraw.4.0.NIHS.b.tar.gz | gnutar xpf - SuperDraw4.0/SuperDraw.pkg/SuperDraw.tar.Z && mkdir out && cd out && uncompress -c < ../SuperDraw4.0/SuperDraw.pkg/SuperDraw.tar.Z | gnutar xpf - && rm -rf $APPDIR/SuperDraw.app && gnutar cf - SuperDraw.app | (cd $APPDIR && gnutar xpf -) && chmod -R a+rX,go-w $APPDIR/SuperDraw.app && cd $T && rm -rf $T/x.sd"
    fi
    applink SuperDraw.app
    ;;
  dotfiles) app dotfiles DotFiles.2.0.NIH.b.tar.gz DotFiles.app DotFiles_v.2.0NIH ;;
  cultureshock)
    # Package payload only (CultureShock.pkg/CultureShock.tar.Z from Nebula 1995), normal tar with ./CultureShock.app.
    if ! done_already cultureshock "$APPDIR/CultureShock.app"; then
      put cultureshock CultureShock.tar.Z || continue
      step cultureshock "$APPDIR/CultureShock.app" \
        "rm -rf $T/x.cs && mkdir $T/x.cs && cd $T/x.cs && uncompress -c < $T/CultureShock.tar.Z | gnutar xpf - && rm -rf $APPDIR/CultureShock.app && gnutar cf - CultureShock.app | (cd $APPDIR && gnutar xpf -) && chmod -R a+rX,go-w $APPDIR/CultureShock.app && cd $T && rm -rf $T/x.cs"
    fi
    applink CultureShock.app
    ;;
  calliope)
    # Calliope needs the fonts Sonata, Calliope and Figures-Normal. CalliopeLibrary has all three. The script
    # installs only Calliope and Figures-Normal (no copyright notice; from the author). The Sonata copy there
    # carries an Adobe copyright, so the user must supply a licensed Sonata font.
    app calliope Calliope.4038.NI.b.tar.gz Calliope.app
    if ! done_already calliope-fonts /LocalLibrary/Fonts/Figures-Normal.font; then
      put calliopelib CalliopeLibrary.d.tar.gz || continue
      step calliope-fonts /LocalLibrary/Fonts/Figures-Normal.font \
        "/bin/mkdirs /LocalLibrary/Fonts; chmod 755 /LocalLibrary /LocalLibrary/Fonts; rm -rf $T/x.cl && mkdir $T/x.cl && cd $T/x.cl && gunzip -c $T/CalliopeLibrary.d.tar.gz | gnutar xpf - Calliope/Fonts/Calliope.font Calliope/Fonts/Figures-Normal.font && cd Calliope/Fonts && rm -rf /LocalLibrary/Fonts/Calliope.font /LocalLibrary/Fonts/Figures-Normal.font && gnutar cf - Calliope.font Figures-Normal.font | (cd /LocalLibrary/Fonts && gnutar xpf -) && chmod -R a+rX,go-w /LocalLibrary/Fonts/Calliope.font /LocalLibrary/Fonts/Figures-Normal.font && cd $T && rm -rf $T/x.cl"
    fi
    ;;
  *) echo "unknown item: $item" >&2 ;;
  esac
done
