#!/bin/sh
set -eu

version=$1
binary=$2
out=$3
dpkg --validate-version "$version"
test "$(dpkg --print-architecture)" = amd64

package=$(mktemp -d)
trap 'rm -rf "$package"' EXIT
chmod 755 "$package"
install -Dm755 "$binary" "$package/usr/bin/garage"
strip --strip-unneeded "$package/usr/bin/garage"
install -Dm755 packaging/deb/garage-admin "$package/usr/sbin/garage-admin"
install -Dm644 packaging/systemd/garage.socket "$package/usr/lib/systemd/system/garage.socket"
install -Dm644 packaging/systemd/garage-web.socket "$package/usr/lib/systemd/system/garage-web.socket"
install -Dm644 packaging/systemd/garage.service "$package/usr/lib/systemd/system/garage.service"
sed -i 's@/usr/local/bin/garage@/usr/bin/garage@' "$package/usr/lib/systemd/system/garage.service"
sed -i '/^Description=/a Documentation=man:garage(1)' "$package/usr/lib/systemd/system/garage.service"
install -Dm644 packaging/systemd/garage.toml "$package/etc/garage.toml"
install -Dm644 LICENSE "$package/usr/share/doc/garage/copyright"
install -Dm644 packaging/deb/README.Debian.md "$package/usr/share/doc/garage/README.Debian"
install -Dm644 packaging/deb/lintian-overrides "$package/usr/share/lintian/overrides/garage"
install -d "$package/usr/share/man/man1"
gzip -n -9 < packaging/deb/garage.1 > "$package/usr/share/man/man1/garage.1.gz"
install -d "$package/usr/share/man/man8"
gzip -n -9 < packaging/deb/garage-admin.8 > "$package/usr/share/man/man8/garage-admin.8.gz"
# The changelog's newest entry is this version (build.sh reads it from there).
test "$(sed -n '1s/^garage (\([^)]*\)).*/\1/p' packaging/deb/changelog)" = "$version"
gzip -n -9 < packaging/deb/changelog > "$package/usr/share/doc/garage/changelog.Debian.gz"
install -d "$package/DEBIAN" debian "$out"
cat > debian/control <<EOF
Source: garage
Section: net
Priority: optional
Maintainer: Garage packaging <jsol@users.noreply.github.com>

Package: garage
Architecture: amd64
Description: S3-compatible object storage with systemd socket activation
EOF
depends=$(dpkg-shlibdeps -O -e"$package/usr/bin/garage" | sed -n 's/^shlibs:Depends=//p')
test -n "$depends"
cat > "$package/DEBIAN/control" <<EOF
Package: garage
Version: $version
Architecture: amd64
Maintainer: Garage packaging <jsol@users.noreply.github.com>
Section: net
Priority: optional
Installed-Size: $(du -sk "$package" | cut -f1)
Depends: $depends, systemd (>= 249), init-system-helpers (>= 1.54), openssl
Homepage: https://github.com/jsol/garage-apt
Description: S3-compatible object storage with systemd socket activation
 Single-node configuration with systemd-owned Unix sockets for the S3 API
 and website endpoint, and private-network RPC and administration endpoints.
 Installed disabled; activation requires an explicit administrator action.
EOF
printf '/etc/garage.toml\n' > "$package/DEBIAN/conffiles"
for script in postinst prerm postrm; do
    install -m755 "packaging/deb/$script" "$package/DEBIAN/$script"
done
(cd "$package" && find usr -type f -print0 | LC_ALL=C sort -z | xargs -0 md5sum) > "$package/DEBIAN/md5sums"
dpkg-deb --root-owner-group --build "$package" "$out/garage_${version}_amd64.deb"
