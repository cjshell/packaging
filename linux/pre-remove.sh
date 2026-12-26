#!/bin/sh
# During an upgrade, dpkg passes a word and RPM passes the number of versions that stay.
case "$1" in
    upgrade | failed-upgrade | deconfigure | [1-9]) exit 0 ;;
esac
if command -v remove-shell >/dev/null; then
    remove-shell /usr/bin/cjsh
else
    sed -i '\|^/usr/bin/cjsh$|d' /etc/shells
fi
