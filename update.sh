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
checksum() { awk -v file="$1" '$2 == file { print $1 }' "$work/SHA256SUMS"; }
arm64=$(checksum "cjsh-$tag-linux-musl-arm64.tar.gz")
x86_64=$(checksum "cjsh-$tag-linux-musl-x86_64.tar.gz")
source_archive="cjsh-$tag-source.tar.gz"
source_sha256=$(checksum "$source_archive")
# MacPorts also checks the RIPEMD-160 digest and the file size of the source archive.
gh release download "$tag" -R cjshell/cjsh -p "$source_archive" -D "$work"
(cd "$work" && printf '%s  %s\n' "$source_sha256" "$source_archive" | shasum -a 256 -c -)
source_rmd160=$(
    { openssl dgst -provider legacy -provider default -rmd160 "$work/$source_archive" 2>/dev/null \
        || openssl dgst -rmd160 "$work/$source_archive"; } | awk '{ print $NF }'
)
source_size=$(wc -c <"$work/$source_archive" | tr -d '[:space:]')
# makepkg uses the checksum of this archive for a Git source.
git clone -q --bare --depth 1 --branch "$tag" https://github.com/cjshell/cjsh.git "$work/cjsh"
git -C "$work/cjsh" -c core.abbrev=no archive --format tar "$tag" >"$work/source.tar"
source=$(shasum -a 256 "$work/source.tar" | cut -d ' ' -f 1)
for checksum in "$arm64" "$x86_64" "$source_sha256" "$source"; do
    test "${#checksum}" -eq 64
done
test "${#source_rmd160}" -eq 40
case $source_size in
    ''|*[!0-9]*) exit 1 ;;
esac
test "$source_size" -gt 0

printf '%s  cjsh-%s-linux-musl-%s.tar.gz\n' "$arm64" "$tag" arm64 "$x86_64" "$tag" x86_64 >linux/SHA256SUMS
perl -pi -e 's/^release: .*/release: 1/' linux/nfpm.yaml
perl -pi -e "s/(version = \")[\d.]+/\${1}$version/;
    s/(x86_64 = \")[0-9a-f]{64}/\${1}$x86_64/;
    s/(arm64 = \")[0-9a-f]{64}/\${1}$arm64/" nix/default.nix
perl -pi -e "s/(pkgver ?= ?).*/\${1}$version/; s/(pkgrel ?= ?).*/\${1}1/;
    s/(#tag=v)[\d.]+/\${1}$version/; s/[0-9a-f]{64}/$source/" aur/cjsh/PKGBUILD aur/cjsh/.SRCINFO
perl -pi -e "s/(github\.setup\s+cjshell\s+cjsh\s+)[\d.]+/\${1}$version/;
    s/^(revision\s+)\d+/\${1}0/;
    s/(rmd160\s+)[0-9a-f]{40}/\${1}$source_rmd160/;
    s/(sha256\s+)[0-9a-f]{64}/\${1}$source_sha256/;
    s/(size\s+)\d+/\${1}$source_size/" macports/shells/cjsh/Portfile
# Change this version last. The script reads it to find out if an update is necessary.
perl -pi -e "s/^version=.*/version=$version/" linux/build.sh
echo "Updated the recipes to $tag"
