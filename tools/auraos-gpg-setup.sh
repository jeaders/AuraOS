#!/bin/bash
# AuraOS: create (or export) the GPG key that signs the AuraOS APT repository
# and the release ISOs.
#
# The PUBLIC key is committed to the repository (it ships inside the ISO at
# /usr/share/keyrings/auraos-archive-keyring.gpg so apt can verify the AuraOS
# repository). The PRIVATE key must never be committed: this script writes it to
# a file you paste into a GitHub Actions secret.
#
# Usage:
#   tools/auraos-gpg-setup.sh              # create the key if missing, export both
#   tools/auraos-gpg-setup.sh --fingerprint
#
# After running it, set these repository secrets (Settings -> Secrets and
# variables -> Actions):
#   AURAOS_GPG_PRIVATE_KEY   the whole content of the printed private-key file
#   AURAOS_GPG_KEY           archive@auraos.local   (the key's UID, used as -u)
#
# The key has NO passphrase on purpose (an automated CI build key): no
# AURAOS_GPG_PASSPHRASE secret is needed.
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

KEY_NAME="AuraOS Archive Signing Key"
KEY_EMAIL="archive@auraos.local"
KEY_UID="${KEY_NAME} <${KEY_EMAIL}>"
KEY_EXPIRE="3y"

PUB_OUT="${REPO_DIR}/distro/packaging/auraos-archive-keyring/auraos-archive-keyring.pub"
PRIV_OUT="${AURAOS_PRIVATE_KEY_OUT:-/tmp/auraos-gpg-private.key}"

# Keep the signing key in its own GnuPG home so it never mixes with your
# personal keyring and so CI and local builds use the exact same setup.
export GNUPGHOME="${AURAOS_GNUPGHOME:-${HOME}/.auraos-gnupg}"
mkdir -p "${GNUPGHOME}"
chmod 700 "${GNUPGHOME}"

if ! command -v gpg >/dev/null 2>&1; then
    echo "ERROR: gpg not found (install the 'gnupg' package)." >&2
    exit 1
fi

if gpg --list-secret-keys "${KEY_EMAIL}" >/dev/null 2>&1; then
    echo "Signing key already present in ${GNUPGHOME}"
    # Guard against the mistake that broke every CI release: gpg's
    # --quick-generate-key prompts for a passphrase (through pinentry) unless
    # --passphrase '' is passed, so a key created by hand - or by an older
    # version of this script - can end up passphrase-protected. CI has no TTY,
    # so a protected key makes every signature fail with "No passphrase given".
    # Detect it (read-only: exporting and parsing a key never needs pinentry)
    # and tell the user how to replace it.
    if gpg --export-secret-keys "${KEY_EMAIL}" 2>/dev/null \
         | gpg --list-packets 2>/dev/null | grep -q 'protected\]'; then
        old_fpr="$(gpg --list-secret-keys --with-colons "${KEY_EMAIL}" | awk -F: '/^fpr:/{print $10; exit}')"
        echo "ERROR: the existing key is passphrase-protected and CI cannot unlock it." >&2
        echo "       Remove it (batch deletion needs the fingerprint), then re-run 'make gpg-key':" >&2
        echo "         gpg --batch --yes --delete-secret-keys ${old_fpr}" >&2
        echo "         gpg --batch --yes --delete-keys ${old_fpr}" >&2
        exit 1
    fi
else
    echo "Generating the AuraOS archive signing key in ${GNUPGHOME} ..."
    # No passphrase on purpose: this is an automated build key used by CI, where
    # there is no human to type one. --passphrase '' is REQUIRED - without it gpg
    # launches pinentry to ask for a passphrase (and fails outright when pinentry
    # is not installed), which is exactly how the key became protected and CI
    # signing broke. The key's secrecy rests on the GitHub secret.
    gpg --batch --passphrase '' --quick-generate-key "${KEY_UID}" rsa3072 sign "${KEY_EXPIRE}"
fi

FPR="$(gpg --list-secret-keys --with-colons "${KEY_EMAIL}" | awk -F: '/^fpr:/{print $10; exit}')"

mkdir -p "$(dirname "${PUB_OUT}")"
gpg --armor --export "${KEY_EMAIL}" > "${PUB_OUT}"
gpg --armor --export-secret-keys "${KEY_EMAIL}" > "${PRIV_OUT}"
chmod 600 "${PRIV_OUT}"

echo
echo "==================================================================="
echo "AuraOS signing key ready"
echo "==================================================================="
echo "Fingerprint : ${FPR}"
echo "Public key  : ${PUB_OUT}   (committed; ships in the ISO)"
echo "Private key : ${PRIV_OUT}"
echo
echo "Next steps - set these GitHub Actions secrets:"
echo "  AURAOS_GPG_PRIVATE_KEY = <the full content of ${PRIV_OUT}>"
echo "  AURAOS_GPG_KEY         = ${KEY_EMAIL}"
echo
echo "Print the private key with:  cat ${PRIV_OUT}"
echo "Then DELETE it:              shred -u ${PRIV_OUT}"
echo "==================================================================="
