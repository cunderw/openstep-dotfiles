#!/bin/sh
# install-netsurf.sh: run on the Mac. It installs turbolent's prebuilt NetSurf in the OPENSTEP guest.
#   sh apps/install-netsurf.sh /path/to/guest
#   GUEST=/path/to/guest sh apps/install-netsurf.sh
# GUEST is the "guest" control script from openstep-qemu-env. The script needs a running guest.
# Steps: download the release archive, check the pinned SHA-256 value, check the archive paths,
# copy the NetSurf.app bundle to /LocalApps in the guest, and set the file modes.
# NetSurf: https://github.com/turbolent/netsurf-openstep
# The script never runs the downloaded program on the Mac. This repository never holds the binary.

tag=3.12-dev-openstep-i386-20261002
name=NetSurf-$tag.tar.gz
url=https://github.com/turbolent/netsurf-openstep/releases/download/$tag/$name
sum=fee0c6165d81efe8c7a7f81abbe083f13ce06bca69d14c7e141e0df085c32202

guest=${1:-$GUEST}
[ -n "$guest" ] && [ -x "$guest" ] || { echo "usage: sh apps/install-netsurf.sh /path/to/guest (or set GUEST)"; exit 1; }

work=`mktemp -d "${TMPDIR:-/tmp}/netsurf.XXXXXX"` || exit 1
trap 'rm -rf "$work"' 0

# The guest socket takes one client. Retry when another client holds it.
g() {
  n=0
  while :; do
    "$guest" "$@" && return 0
    n=`expr $n + 1`
    [ $n -ge 8 ] && return 1
    echo "guest busy, retry in 15 s"; sleep 15
  done
}

curl -fsSL -o "$work/$name" "$url" || { echo "download failed"; exit 1; }
got=`shasum -a 256 "$work/$name" | awk '{print $1}'`
[ "$got" = "$sum" ] || { echo "SHA-256 mismatch: $got"; exit 1; }

# Only NetSurf.app/... (plus a few top-level text files) may be in the archive. No absolute path, no "..".
bad=`tar tzf "$work/$name" | awk '/^\// || /\.\./ || (!/^NetSurf\.app(\/|$)/ && !/^(README|BUILDING|VALIDATION)\.txt$/ && !/^SOURCE-MANIFEST\.json$/)'`
[ -z "$bad" ] || { echo "unexpected archive paths:"; echo "$bad"; exit 1; }

# The OPENSTEP tar has no -z option, so unpack the gzip layer here.
gunzip -c "$work/$name" > "$work/NetSurf.tar" || exit 1

g put "$work/NetSurf.tar" /tmp/NetSurf.tar >/dev/null || { echo "copy failed"; exit 1; }
# Do not use mkdir -p in the guest: it makes a directory named "-p". A fresh install has no /LocalApps.
g '[ -d /LocalApps ] || { mkdir /LocalApps && chmod 755 /LocalApps; }; cd /LocalApps && tar xf /tmp/NetSurf.tar NetSurf.app && chown -R root NetSurf.app && find NetSurf.app -type d -exec chmod 755 {} \; && find NetSurf.app -type f -exec chmod 644 {} \; && chmod 755 NetSurf.app/NetSurf; rm -f /tmp/NetSurf.tar; ls -l /LocalApps/NetSurf.app/NetSurf'
case "`"$guest" 'ls /LocalApps/NetSurf.app/NetSurf' 2>&1`" in
  */LocalApps/NetSurf.app/NetSurf*"not found"*|"") echo "install failed: /LocalApps/NetSurf.app/NetSurf is missing"; exit 1 ;;
esac
echo "Done. Open /LocalApps/NetSurf.app from Workspace."
