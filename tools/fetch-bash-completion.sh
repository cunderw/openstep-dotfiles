#!/bin/sh
# fetch-bash-completion.sh: run on the Mac (or any host with curl and tar). It downloads bash-completion 1.3
# and writes bash-completion-1.3-openstep.tar.gz in the current directory.
# bash-completion 1.3 is the last release for bash 3.2.
#   sh tools/fetch-bash-completion.sh
# The script checks the download against a pinned SHA-256 value. The upstream project publishes no checksum,
# so the value is the one we measured on 2026-12-02 for the GitHub tag archive of tag 1.3
# (tag object commit f21509ab27825853bc16cc7c9572187445c03920).
# The OPENSTEP tar cannot read the pax format of the GitHub archive. The script therefore writes a ustar archive.
# The new archive holds only the files bash needs: bash_completion, completions/, and the licence and README files.
# Then copy the archive into the guest and run "sh install.sh" there as root.

url=https://github.com/scop/bash-completion/archive/refs/tags/1.3.tar.gz
sum=e0edb2540cc7e8904a9e517983e8a2c3a27fc2d80f6210398fca2a1c093224ae
out=bash-completion-1.3-openstep.tar.gz

work=`mktemp -d "${TMPDIR:-/tmp}/bashcomp.XXXXXX"` || exit 1
trap 'rm -rf "$work"' 0

curl -fsSL -o "$work/src.tar.gz" "$url" || { echo "fetch: download failed"; exit 1; }
if command -v sha256sum >/dev/null 2>&1; then
  got=`sha256sum "$work/src.tar.gz" | awk '{print $1}'`
else
  got=`shasum -a 256 "$work/src.tar.gz" | awk '{print $1}'`
fi
if [ "$got" != "$sum" ]; then
  echo "fetch: checksum mismatch"
  echo "  expected $sum"
  echo "  got      $got"
  exit 1
fi

mkdir "$work/x" && tar xzf "$work/src.tar.gz" -C "$work/x" || exit 1
d=$work/x/bash-completion-1.3
[ -f "$d/bash_completion" ] || { echo "fetch: unexpected archive layout"; exit 1; }

# COPYFILE_DISABLE stops macOS tar from adding AppleDouble files.
( cd "$work/x" && COPYFILE_DISABLE=1 tar --format ustar -czf "$work/out.tar.gz" \
    bash-completion-1.3/bash_completion bash-completion-1.3/completions \
    bash-completion-1.3/COPYING bash-completion-1.3/README \
    bash-completion-1.3/CHANGES bash-completion-1.3/AUTHORS ) || exit 1
cp "$work/out.tar.gz" "$out" || exit 1
echo "wrote $out"
