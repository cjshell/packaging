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
            deb)
                image=debian:bookworm
                install="dpkg -i /packages/*_$cpu.deb"
                again=$install
                remove="dpkg -r cjsh"
                ;;
            rpm)
                image=fedora:44
                install="rpm -i /packages/*.$arch.rpm"
                again="rpm -U --force /packages/*.$arch.rpm"
                remove="rpm -e cjsh"
                ;;
            apk)
                image=alpine:3.22
                install="apk add --no-network --allow-untrusted /packages/*_$arch.apk"
                again=$install
                remove="apk del --no-network cjsh"
                ;;
        esac
        docker run --rm --network none --platform "linux/$cpu" -v "$PWD/dist:/packages:ro" \
            "$image" sh -ec "$install
                test -s /usr/share/man/man1/cjsh.1
                test -s /usr/share/licenses/cjsh/LICENSE
                test -s /usr/share/licenses/cjsh/THIRD_PARTY_NOTICES
                cjsh --version
                test \"\$(cjsh -c 'echo hello')\" = hello
                registered() { grep -cx /usr/bin/cjsh /etc/shells || true; }
                test \"\$(registered)\" = 1
                $again
                test \"\$(registered)\" = 1
                $remove
                test \"\$(registered)\" = 0
                grep -qx /bin/sh /etc/shells"
    done
done
