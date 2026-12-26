#!/bin/sh
set -eu
cd "$(dirname "$0")"
version=2.0.3
base="https://github.com/cjshell/cjsh/releases/download/v$version"
# nFPM v2.49.2
image=ghcr.io/goreleaser/nfpm@sha256:e99e1949b642d2062086ad5d26e83259ff063ee5e05d7dfec2d031af6d3e9c61
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p dist
for cpu in x86_64 arm64; do
    archive="cjsh-v$version-linux-musl-$cpu.tar.gz"
    checksum=$(awk -v file="$archive" '$2 == file { print $1 }' SHA256SUMS)
    test "${#checksum}" -eq 64
    curl -fLsS --retry 3 "$base/$archive" -o "$work/$archive"
    (cd "$work" && printf '%s  %s\n' "$checksum" "$archive" | shasum -a 256 -c -)
done
for cpu in x86_64 arm64; do
    arch=$cpu
    if [ "$cpu" = x86_64 ]; then arch=amd64; fi
    dir="cjsh-v$version-linux-musl-$cpu"
    tar -xzf "$work/$dir.tar.gz" -C "$work"
    cp nfpm.yaml post-install.sh pre-remove.sh "$work/$dir/"
    for format in deb rpm apk; do
        docker run --rm --network none --user "$(id -u):$(id -g)" \
            -v "$work/$dir:/src:ro" -v "$PWD/dist:/dist" -w /src \
            -e ARCH="$arch" -e VERSION="$version" "$image" \
            package --packager "$format" --target /dist/
    done
done
