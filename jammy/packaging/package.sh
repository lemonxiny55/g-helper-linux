#!/usr/bin/env bash
set -euo pipefail
umask 022
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
p="$root/jammy/packaging"
out="$root/release-out"
version=1.0.101-1+jammy5~rc3
archive="$out/ghelper-jammy_${version}_amd64.deb"
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
chmod 0755 "$stage"
[ -x "$out/ghelper" ]
desktop-file-validate "$p/ghelper-jammy.desktop"
install -Dm755 "$out/ghelper" "$stage/opt/ghelper-jammy/1.0.101/ghelper"
install -Dm755 "$p/launch-installed.sh" "$stage/opt/ghelper-jammy/1.0.101/launch"
install -Dm755 "$p/hardware-access.sh" "$stage/usr/sbin/ghelper-jammy-access"
install -Dm755 "$p/restore-battery-limit" "$stage/usr/lib/ghelper-jammy/restore-battery-limit"
install -Dm644 "$p/restore-battery-limit.py" "$stage/usr/lib/ghelper-jammy/restore-battery-limit.py"
install -Dm644 "$p/hardware-sysfs.sh" "$stage/usr/lib/ghelper-jammy/hardware-sysfs.sh"
install -Dm644 "$p/ghelper-jammy-battery@.service" "$stage/lib/systemd/system/ghelper-jammy-battery@.service"
install -Dm644 "$p/cpu-limit.py" "$stage/usr/lib/ghelper-jammy/cpu-limit.py"
install -Dm644 "$p/ghelper-jammy-cpu.service" "$stage/lib/systemd/system/ghelper-jammy-cpu.service"
install -Dm644 "$p/72-ghelper-jammy.rules" "$stage/lib/udev/rules.d/72-ghelper-jammy.rules"
install -Dm644 "$p/ghelper-jammy.desktop" "$stage/usr/share/applications/ghelper-jammy.desktop"
desktop-file-validate "$p/ghelper-jammy-autostart.desktop"
install -Dm644 "$p/ghelper-jammy-autostart.desktop" "$stage/etc/xdg/autostart/ghelper-jammy.desktop"
install -Dm644 "$root/install/ghelper.png" "$stage/usr/share/icons/hicolor/256x256/apps/ghelper-jammy.png"
install -Dm644 "$root/LICENSE" "$stage/usr/share/doc/ghelper-jammy/copyright"
for doc in THIRD-PARTY.md SOURCE-REFERENCES.tsv CHANGELOG.md VALIDATION.md RELEASE-NOTES.md; do
    install -Dm644 "$root/jammy/docs/$doc" "$stage/usr/share/doc/ghelper-jammy/$doc"
done
for guide in README.md README.zh-CN.md; do
    install -Dm644 "$root/jammy/$guide" "$stage/usr/share/doc/ghelper-jammy/$guide"
done
for notice in "$root"/jammy/licenses/*.txt; do
    install -Dm644 "$notice" "$stage/usr/share/doc/ghelper-jammy/licenses/${notice##*/}"
done
mkdir -p "$stage/DEBIAN" "$stage/usr/bin"
ln -s /opt/ghelper-jammy/1.0.101/launch "$stage/usr/bin/ghelper-jammy"
install -m755 "$p"/{postinst,prerm,postrm} "$stage/DEBIAN/"
cat > "$stage/DEBIAN/control" <<EOF_CONTROL
Package: ghelper-jammy
Version: $version
Architecture: amd64
Maintainer: G-Helper Jammy Maintainers <jammy-maintainers@users.noreply.github.com>
Section: utils
Priority: optional
Depends: libc6 (>= 2.34), libgcc-s1, zlib1g, libicu70, libssl3, libfontconfig1, libx11-6, libx11-xcb1, libice6, libsm6, libgl1, libegl1, libwayland-client0, libpipewire-0.3-0, bubblewrap, util-linux, libnotify-bin, python3, udev, systemd
Description: Unofficial G-Helper Linux preview for Ubuntu 22.04
 Isolated graphical monitoring with independently selectable ASUS fan,
 ACPI battery threshold and Balanced CPU frequency ceiling access.
EOF_CONTROL
export SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(git -C "$root" log -1 --format=%ct 2>/dev/null || date +%s)}
dpkg-deb --root-owner-group --build "$stage" "$archive"
(cd "$out" && sha256sum "${archive##*/}" > "${archive##*/}.sha256")
