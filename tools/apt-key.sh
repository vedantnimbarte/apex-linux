#!/bin/bash
# Make Osprey's apt signing key (once). Writes the public key into the tree, where package.sh picks it up and
# switches installed systems from "Trusted: yes" to checking signatures, and prints the private key for the
# APT_SIGNING_KEY secret that .github/workflows/apt.yml signs with.
#
#   bash tools/apt-key.sh
#   gh secret set APT_SIGNING_KEY < "$GNUPGHOME/osprey-apt-private.asc"    # then delete that file
#   git add config/includes.chroot/usr/share/keyrings/osprey-archive-keyring.asc
#
# Set the secret before the public key reaches main: the workflow refuses to publish unsigned once it's there.
# Keep an offline copy of the private key; losing it means shipping a new key in an update signed by the old.
set -euo pipefail
SRC=$(cd "$(dirname "$0")/.." && pwd)
PUB=$SRC/config/includes.chroot/usr/share/keyrings/osprey-archive-keyring.asc
[ ! -e "$PUB" ] || { echo "$PUB exists already" >&2; exit 1; }
export GNUPGHOME=${GNUPGHOME:-$(mktemp -d)}
chmod 700 "$GNUPGHOME"
gpg --batch --passphrase '' --quick-gen-key "Osprey archive signing key" ed25519 sign 5y
fpr=$(gpg --batch --list-keys --with-colons | awk -F: '/^fpr/ { print $10; exit }')
mkdir -p "$(dirname "$PUB")"
gpg --batch --armor --export "$fpr" > "$PUB"
umask 077
gpg --batch --armor --export-secret-keys "$fpr" > "$GNUPGHOME/osprey-apt-private.asc"
echo "public key:  $PUB ($fpr)"
echo "private key: $GNUPGHOME/osprey-apt-private.asc"
echo "next: gh secret set APT_SIGNING_KEY < $GNUPGHOME/osprey-apt-private.asc"
