#!/bin/sh
set -eu

garage --version
test "$(stat -c %a:%U /usr/sbin/garage-admin)" = 755:root
sh -n /usr/sbin/garage-admin
# Not running here: garage-admin must say so and fail.
if garage-admin status 2>/tmp/garage-admin.err; then echo "garage-admin ran without garage" >&2; exit 1; fi
grep -q "garage.service is not running" /tmp/garage-admin.err
# Installing must not change the mode of / (podman uses 555, Docker 755).
case $(stat -c %a /) in 755 | 555) ;; *) echo "unexpected mode of /" >&2; exit 1 ;; esac
systemd-analyze verify /usr/lib/systemd/system/garage.socket /usr/lib/systemd/system/garage-web.socket /usr/lib/systemd/system/garage.service
test "$(stat -c %a /etc/garage-rpc-secret)" = 600
test "$(stat -c %u /etc/garage-rpc-secret)" = 0
grep -Eq '^[0-9a-f]{64}$' /etc/garage-rpc-secret
test -f /etc/garage.toml
test ! -e /etc/systemd/system/sockets.target.wants/garage.socket
test ! -e /etc/systemd/system/sockets.target.wants/garage-web.socket
test ! -e /etc/systemd/system/multi-user.target.wants/garage.service
dpkg -i /out/*.deb
test ! -e /etc/systemd/system/sockets.target.wants/garage.socket
test ! -e /etc/systemd/system/sockets.target.wants/garage-web.socket
test ! -e /etc/systemd/system/multi-user.target.wants/garage.service
systemctl --root=/ enable garage.socket garage-web.socket garage.service
secret=$(cat /etc/garage-rpc-secret)
printf '\n# Local configuration survives upgrades.\n' >> /etc/garage.toml
dpkg -i /out/*.deb
test "$(cat /etc/garage-rpc-secret)" = "$secret"
grep -q 'Local configuration survives upgrades' /etc/garage.toml
test -L /etc/systemd/system/sockets.target.wants/garage.socket
test -L /etc/systemd/system/sockets.target.wants/garage-web.socket
test -L /etc/systemd/system/multi-user.target.wants/garage.service
systemctl --root=/ disable garage.socket garage-web.socket garage.service
dpkg -i /out/*.deb
test ! -e /etc/systemd/system/sockets.target.wants/garage.socket
test ! -e /etc/systemd/system/sockets.target.wants/garage-web.socket
test ! -e /etc/systemd/system/multi-user.target.wants/garage.service
systemctl --root=/ enable garage.socket garage-web.socket garage.service
install -d /var/lib/garage
printf 'preserve data\n' > /var/lib/garage/package-test
dpkg --remove garage
test ! -e /etc/systemd/system/sockets.target.wants/garage.socket
test ! -e /etc/systemd/system/sockets.target.wants/garage-web.socket
test ! -e /etc/systemd/system/multi-user.target.wants/garage.service
test -f /etc/garage-rpc-secret
dpkg --purge garage
test ! -e /etc/garage.toml
test ! -e /etc/garage-rpc-secret
test -f /var/lib/garage/package-test
