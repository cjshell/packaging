#!/bin/sh
# chsh accepts only the shells that /etc/shells lists. Fedora has no add-shell.
if command -v add-shell >/dev/null; then
    add-shell /usr/bin/cjsh
elif ! grep -qxF /usr/bin/cjsh /etc/shells; then
    echo /usr/bin/cjsh >>/etc/shells
fi
