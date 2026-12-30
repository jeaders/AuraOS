#!/bin/bash
# AuraOS: assemble and sign the APT repository from the built auraos-* packages.
#
# The result is a standard flat APT repository:
#
#   <out>/pool/main/<letter>/<package>/<package>_<ver>_<arch>.deb
#   <out>/dists/trixie/main/binary-amd64/Packages(.gz)
#   <out>/dists/trixie/Release
#   <out>/dists/trixie/InRelease      (clearsigned, if a key is available)
#   <out>/dists/trixie/Release.gpg
#
# It is published by CI to the gh-pages branch under /apt, which GitHub Pages
# then serves at https://jeaders.github.io/AuraOS/apt - the exact URL baked into
# the ISO's /etc/apt/sources.list.d/auraos.list.
#
# Usage: tools/build-apt-repo.sh <debs-dir> <out-dir>
#
# Signing: set GNUPGHOME and AURAOS_GPG_KEY (a key id or its UID); without a key
# the repository is still built but left UNSIGNED, which apt will refuse. CI
# therefore treats a missing key as an error (see the workflow).
set -e

DEBS_DIR="${1:?usage: build-apt-repo.sh <debs-dir> <out-dir>}"
OUT_DIR="${2:?usage: build-apt-repo.sh <debs-dir> <out-dir>}"

CODENAME="trixie"
COMPONENT="main"
ARCH="amd64"

command -v dpkg-scanpackages >/dev/null 2>&1 || {
    echo "ERROR: dpkg-scanpackages not found (install 'dpkg-dev')." >&2; exit 1; }
command -v apt-ftparchive >/dev/null 2>&1 || {
    echo "ERROR: apt-ftparchive not found (install 'apt-utils')." >&2; exit 1; }

shopt -s nullglob
debs=( "${DEBS_DIR}"/*.deb )
shopt -u nullglob
[ "${#debs[@]}" -gt 0 ] || { echo "ERROR: no .deb files in ${DEBS_DIR}" >&2; exit 1; }

rm -rf "${OUT_DIR}"
mkdir -p "${OUT_DIR}/pool/${COMPONENT}" "${OUT_DIR}/dists/${CODENAME}/${COMPONENT}/binary-${ARCH}"

# Lay the packages out in the pool/ structure apt expects.
for deb in "${debs[@]}"; do
    pkg="$(dpkg-deb -f "${deb}" Package)"
    letter="${pkg:0:1}"
    mkdir -p "${OUT_DIR}/pool/${COMPONENT}/${letter}/${pkg}"
    cp "${deb}" "${OUT_DIR}/pool/${COMPONENT}/${letter}/${pkg}/"
done

cd "${OUT_DIR}"
echo "==> indexing packages"
dpkg-scanpackages --arch "${ARCH}" "pool" /dev/null \
    > "dists/${CODENAME}/${COMPONENT}/binary-${ARCH}/Packages"
gzip -9kf "dists/${CODENAME}/${COMPONENT}/binary-${ARCH}/Packages"

echo "==> generating Release"
apt-ftparchive \
    -o APT::FTPArchive::Release::Origin="AuraOS" \
    -o APT::FTPArchive::Release::Label="AuraOS" \
    -o APT::FTPArchive::Release::Suite="${CODENAME}" \
    -o APT::FTPArchive::Release::Codename="${CODENAME}" \
    -o APT::FTPArchive::Release::Components="${COMPONENT}" \
    -o APT::FTPArchive::Release::Architectures="${ARCH}" \
    -o APT::FTPArchive::Release::Description="AuraOS package repository" \
    release "dists/${CODENAME}" > "dists/${CODENAME}/Release"

if [ -n "${AURAOS_GPG_KEY:-}" ]; then
    echo "==> signing Release as ${AURAOS_GPG_KEY}"
    # CI has no controlling TTY, so gpg's default pinentry aborts with
    # "Inappropriate ioctl for device" and plain batch mode dies with
    # "Sorry, we are in batchmode - can't get input". Loopback mode feeds gpg
    # the passphrase from a file descriptor instead of launching pinentry; the
    # agent must have allow-loopback-pinentry enabled to accept it.
    #
    # The passphrase comes through fd 3, not --passphrase: gpg treats an empty
    # --passphrase argument as "No passphrase given" (the exact CI failure), and
    # a here-string always ends in a newline so the empty case still supplies one
    # (empty) passphrase line. Set AURAOS_GPG_PASSPHRASE when the key has one.
    gpg_home="$(gpgconf --list-dirs homedir 2>/dev/null || true)"
    [ -n "${gpg_home}" ] || gpg_home="${HOME}/.gnupg"
    mkdir -p "${gpg_home}"
    if ! grep -qs '^allow-loopback-pinentry' "${gpg_home}/gpg-agent.conf" 2>/dev/null; then
        printf 'allow-loopback-pinentry\n' >> "${gpg_home}/gpg-agent.conf"
        gpgconf --reload gpg-agent >/dev/null 2>&1 || true
    fi
    rm -f "dists/${CODENAME}/InRelease" "dists/${CODENAME}/Release.gpg"
    gpg --batch --yes --pinentry-mode loopback --passphrase-fd 3 \
        --local-user "${AURAOS_GPG_KEY}" \
        --clearsign -o "dists/${CODENAME}/InRelease" "dists/${CODENAME}/Release" \
        3<<<"${AURAOS_GPG_PASSPHRASE:-}"
    gpg --batch --yes --pinentry-mode loopback --passphrase-fd 3 \
        --local-user "${AURAOS_GPG_KEY}" \
        -abs -o "dists/${CODENAME}/Release.gpg" "dists/${CODENAME}/Release" \
        3<<<"${AURAOS_GPG_PASSPHRASE:-}"
    echo "    signed: InRelease + Release.gpg"
else
    echo "::warning::AURAOS_GPG_KEY not set - the repository is UNSIGNED and apt will reject it."
fi

echo "APT repository ready: ${OUT_DIR}"
