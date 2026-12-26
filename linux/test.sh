#!/bin/sh
set -eu
cd "$(dirname "$0")"
for cpu in amd64 arm64; do
    case "$cpu" in
        amd64) arch=x86_64 ;;
        arm64) arch=aarch64 ;;
    esac
    for format in deb rpm apk; do
        case "$format" in
            deb) image=debian:bookworm; install="dpkg -i /packages/*_$cpu.deb" ;;
            rpm) image=fedora:44; install="rpm -i /packages/*.$arch.rpm" ;;
            apk) image=alpine:3.22; install="apk add --no-network --allow-untrusted /packages/*_$arch.apk" ;;
        esac
        docker run --rm --network none --platform "linux/$cpu" -v "$PWD/dist:/packages:ro" \
            "$image" sh -ec "$install
                test -s /usr/share/licenses/cjsh/LICENSE
                test -s /usr/share/licenses/cjsh/THIRD_PARTY_NOTICES
                cjsh --version
                test \"\$(cjsh -c 'echo hello')\" = hello"
    done
done
