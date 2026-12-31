#!/usr/bin/env bash
# make-site.sh: assemble the static site that is published to GitHub Pages.
#
# Usage: bin/make-site.sh <repo-dir> <out-dir> <gpg-fingerprint>
#
#   <repo-dir>          OSTree repo after `flatpak build-update-repo --gpg-sign`
#   <out-dir>           created from scratch; receives
#                         repo/               the repo itself
#                         index.flatpakrepo   what `flatpak remote-add` consumes
#   <gpg-fingerprint>   key whose public half is embedded in index.flatpakrepo;
#                       it must be in the current GPG keyring
#
# GITHUB_REPOSITORY (<owner>/<name>) gives the public URLs.

set -euo pipefail

if [[ $# -ne 3 ]]; then
    sed -n '2,/^$/{s/^# \{0,1\}//;p;}' "$0" >&2
    exit 2
fi

REPO_DIR="$1"
OUT_DIR="$2"
FINGERPRINT="$3"
: "${GITHUB_REPOSITORY:?set GITHUB_REPOSITORY to <owner>/<name>}"
OWNER="${GITHUB_REPOSITORY%%/*}"
NAME="${GITHUB_REPOSITORY#*/}"

for file in summary summary.sig; do
    [[ -f "$REPO_DIR/$file" ]] || {
        echo "make-site: $REPO_DIR/$file is missing; run 'flatpak build-update-repo --gpg-sign' first" >&2
        exit 1
    }
done

# Clients verify commits and the summary against this key, so an empty one would
# publish a remote that installs nothing.
GPG_KEY="$(gpg --export "$FINGERPRINT" | base64 | tr -d '\n')"
[[ -n "$GPG_KEY" ]] || {
    echo "make-site: no public key for '$FINGERPRINT' in the GPG keyring" >&2
    exit 1
}

rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"
cp -a "$REPO_DIR" "$OUT_DIR/repo"

cat > "$OUT_DIR/index.flatpakrepo" <<REPO
[Flatpak Repo]
Title=Unofficial Flatpaks
Url=https://${OWNER}.github.io/${NAME}/repo
Homepage=https://github.com/${GITHUB_REPOSITORY}
Comment=Unofficial Flatpak builds that Flathub does not carry
GPGKey=${GPG_KEY}
REPO

echo "Site written to $OUT_DIR ($(du -sh "$OUT_DIR" | cut -f1))"
