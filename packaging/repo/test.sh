#!/bin/bash
# Checks for the signed-repository installer. add_signed_repo is shared
# verbatim with the other products' installers (Ghost, iCloud for Omarchy, Cloud Calendar), and each
# repository pins its hash: change them all together.
set -euo pipefail
cd "$(dirname "$0")"

bash -n install.sh

hash_of() { sed -n '/^# --- add_signed_repo (shared) ---$/,/^# --- end add_signed_repo ---$/p' "$1" | sed '1d;$d' | sha256sum | cut -d' ' -f1; }
[[ "$(hash_of install.sh)" == "$(cat add_signed_repo.sha256)" ]] \
  || { echo "add_signed_repo in install.sh differs from the pinned shared copy" >&2; exit 1; }

grep -q '^SIGNING_KEY_FINGERPRINT=[0-9A-F]\{40\}$' install.sh \
  || { echo "install.sh has no signing key fingerprint pinned" >&2; exit 1; }

# The README's install command runs the installer only after checking it: a
# release's install.sh by its version, with the SHA-256 it must have. Nothing
# there pipes a download into a shell. The pinned file is this tree's
# install.sh, or, once install.sh has changed after a release, still that
# release's (the published file, held to its tag where the tag is here) until
# the next version: a tree whose package.json has moved on must pin its own
# install.sh. bin/release refuses a pin that is not what its version publishes.
page=../../README.md
! grep -nE '\|[[:space:]]+(sudo[[:space:]]+)?(ba|z)?sh([[:space:]]|$)' "$page" \
  || { echo "README.md pipes into a shell: download install.sh, check its SHA-256, then run it" >&2; exit 1; }
pin=$(sed -n 's|^curl -fsSLO https://github.com/ferdousbhai/keep-going/releases/download/v\([0-9.]*\)/install.sh$|\1|p' "$page")
pin_hash=$(sed -n "s/^sudo bash -c 'f=\$(mktemp) && trap \"rm -f \$f\" EXIT && cp install.sh \"\$f\" && echo \"\([0-9a-f]\{64\}\)  \$f\" | sha256sum -c && bash \"\$f\"'\$/\1/p" "$page")
[[ $pin =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && $pin_hash =~ ^[0-9a-f]{64}$ ]] \
  || { echo "README.md needs exactly one checked install command (curl -fsSLO of a release's install.sh, then root checks a copy of it and runs that copy)" >&2; exit 1; }
tree_hash=$(sha256sum install.sh | cut -d' ' -f1)
version=$(sed -n 's/^  "version": "\(.*\)",$/\1/p' ../../package.json | head -1)
pin_note="this tree's install.sh"
if [[ $pin_hash != "$tree_hash" ]]; then
  [[ $pin == "$version" ]] \
    || { echo "README.md installs v$pin's install.sh, which is not this tree's: point it at v$version and SHA-256 $tree_hash" >&2; exit 1; }
  pin_note="v$pin's published install.sh (the tree's has changed since; the next release moves the pin)"
  if tagged=$(git show "v$pin:packaging/repo/install.sh" 2>/dev/null | sha256sum | cut -d' ' -f1) && git rev-parse -q --verify "v$pin^{commit}" >/dev/null 2>&1; then
    [[ $pin_hash == "$tagged" ]] \
      || { echo "README.md checks v$pin's install.sh against a SHA-256 that is not the tagged file's ($tagged)" >&2; exit 1; }
  else
    pin_note+=", not compared: no v$pin tag here"
  fi
fi

echo "ok - installer syntax, shared add_signed_repo hash and pinned key; README installs $pin_note"
