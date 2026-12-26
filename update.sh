#!/bin/sh
# Points each recipe to the latest stable cjsh release.
set -eu
cd "$(dirname "$0")"
tag=$(gh release view -R cjshell/cjsh --json tagName -q .tagName)
version=${tag#v}
if grep -qx "version=$version" linux/build.sh; then
    echo "The recipes already use $tag"
    exit 0
fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
gh release download "$tag" -R cjshell/cjsh -p SHA256SUMS -D "$work"
# Only the release workflow of cjsh can sign this file.
gh attestation verify "$work/SHA256SUMS" -R cjshell/cjsh \
    --signer-workflow cjshell/cjsh/.github/workflows/release.yml
checksum() { awk -v file="cjsh-$tag-linux-musl-$1.tar.gz" '$2 == file { print $1 }' "$work/SHA256SUMS"; }
arm64=$(checksum arm64)
x86_64=$(checksum x86_64)
# makepkg uses the checksum of this archive for a Git source.
git clone -q --bare --depth 1 --branch "$tag" https://github.com/cjshell/cjsh.git "$work/cjsh"
git -C "$work/cjsh" -c core.abbrev=no archive --format tar "$tag" >"$work/source.tar"
source=$(shasum -a 256 "$work/source.tar" | cut -d ' ' -f 1)
for checksum in "$arm64" "$x86_64" "$source"; do
    test "${#checksum}" -eq 64
done

printf '%s  cjsh-%s-linux-musl-%s.tar.gz\n' "$arm64" "$tag" arm64 "$x86_64" "$tag" x86_64 >linux/SHA256SUMS
perl -pi -e 's/^release: .*/release: 1/' linux/nfpm.yaml
perl -pi -e "s/(version = \")[\d.]+/\${1}$version/;
    s/(x86_64 = \")[0-9a-f]{64}/\${1}$x86_64/;
    s/(arm64 = \")[0-9a-f]{64}/\${1}$arm64/" nix/default.nix
perl -pi -e "s/(pkgver ?= ?).*/\${1}$version/; s/(pkgrel ?= ?).*/\${1}1/;
    s/(#tag=v)[\d.]+/\${1}$version/; s/[0-9a-f]{64}/$source/" aur/cjsh/PKGBUILD aur/cjsh/.SRCINFO
# Change this version last. The script reads it to find out if an update is necessary.
perl -pi -e "s/^version=.*/version=$version/" linux/build.sh
echo "Updated the recipes to $tag"
