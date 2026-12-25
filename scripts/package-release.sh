#!/bin/sh
# Package a built release binary into distributable archives/packages.
#
# Usage:
#   ./scripts/package-release.sh <target-triple> [output-dir]
#
# Examples:
#   cargo build --release --locked --target x86_64-unknown-linux-musl
#   ./scripts/package-release.sh x86_64-unknown-linux-musl dist
#
#   cargo build --release --locked --target aarch64-apple-darwin
#   ./scripts/package-release.sh aarch64-apple-darwin dist
set -eu
umask 022

if [ $# -lt 1 ] || [ $# -gt 2 ]; then
    printf '%s\n' "Usage: $0 <target-triple> [output-dir]" >&2
    exit 1
fi

TRIPLE=$1
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TARGET=${CARGO_TARGET_DIR:-$ROOT/target}
OUT=${2:-$ROOT/dist}
case "$OUT" in
    /*) ;;
    *) OUT="$PWD/$OUT" ;;
esac

VERSION=$(sed -n 's/^version = "\([^"]*\)"/\1/p' "$ROOT/Cargo.toml" | head -n 1)
BINARY="$TARGET/$TRIPLE/release/monet"

if [ ! -f "$BINARY" ]; then
    printf '%s\n' "Missing $BINARY; build the $TRIPLE target first." >&2
    exit 1
fi

case "$TRIPLE" in
    x86_64-unknown-linux-*)
        OS=linux
        ARCH=x86_64
        DEB_ARCH=amd64
        RPM_ARCH=x86_64
        ;;
    aarch64-unknown-linux-*)
        OS=linux
        ARCH=aarch64
        DEB_ARCH=arm64
        RPM_ARCH=aarch64
        ;;
    aarch64-apple-darwin)
        OS=macos
        ARCH=aarch64
        ;;
    x86_64-apple-darwin)
        OS=macos
        ARCH=x86_64
        ;;
    *)
        printf '%s\n' "Unsupported target triple: $TRIPLE" >&2
        exit 1
        ;;
esac

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT HUP INT TERM
mkdir -p "$OUT"

package_tar() {
    tar_root="$STAGE/tar"
    mkdir -p "$tar_root"
    install -m 0755 "$BINARY" "$tar_root/monet"
    install -m 0644 "$ROOT/LICENSE" "$tar_root/LICENSE"
    install -m 0644 "$ROOT/README.md" "$tar_root/README.md"
    tar -C "$tar_root" -czf "$OUT/monet-$VERSION-$OS-$ARCH.tar.gz" monet LICENSE README.md
    printf '%s\n' "Wrote $OUT/monet-$VERSION-$OS-$ARCH.tar.gz"
}

package_deb() {
    deb_root="$STAGE/deb"
    mkdir -p "$deb_root/DEBIAN" "$deb_root/usr/bin" "$deb_root/usr/share/doc/monet"
    chmod 0755 "$deb_root"
    install -m 0755 "$BINARY" "$deb_root/usr/bin/monet"
    install -m 0644 "$ROOT/LICENSE" "$deb_root/usr/share/doc/monet/copyright"
    install -m 0644 "$ROOT/README.md" "$deb_root/usr/share/doc/monet/README.md"
    glibc=$(grep -ao 'GLIBC_[0-9][0-9.]*' "$BINARY" 2>/dev/null | sed 's/GLIBC_//' | sort -Vu | tail -n 1 || true)
    if [ -n "$glibc" ]; then
        depends="libc6 (>= $glibc), libgcc-s1, coreutils"
    else
        depends="coreutils"
    fi
    cat > "$deb_root/DEBIAN/control" <<EOF
Package: monet
Version: $VERSION
Section: net
Priority: optional
Architecture: $DEB_ARCH
Homepage: https://github.com/Hexopan-Lab/monet
Depends: $depends
Maintainer: Hexopan Lab <https://github.com/Hexopan-Lab/monet>
Description: terminal network monitor with live charts
 Live download, upload, connection, latency and event views in the terminal.
EOF
    dpkg-deb --build --root-owner-group "$deb_root" "$OUT/monet-$VERSION-linux-$ARCH.deb" >/dev/null
    printf '%s\n' "Wrote $OUT/monet-$VERSION-linux-$ARCH.deb"
}

package_rpm() {
    rpm_top="$STAGE/rpmbuild"
    rpm_version=$(printf '%s' "$VERSION" | tr '-' '~')
    mkdir -p "$rpm_top/BUILD" "$rpm_top/RPMS" "$rpm_top/SOURCES" "$rpm_top/SPECS" "$rpm_top/SRPMS"
    glibc=$(grep -ao 'GLIBC_[0-9][0-9.]*' "$BINARY" 2>/dev/null | head -n 1 || true)
    if [ -n "$glibc" ]; then
        autoreq="yes"
    else
        autoreq="no"
    fi
    cat > "$rpm_top/SPECS/monet.spec" <<EOF
%define debug_package %{nil}
%define _build_id_links none

Name:           monet
Version:        $rpm_version
Release:        1
Summary:        Terminal network monitor for Linux and macOS
License:        MIT
URL:            https://github.com/Hexopan-Lab/monet
AutoReqProv:    $autoreq
Requires:       coreutils

%description
Live traffic, sockets, per-app flows, latency and events in one
keyboard-driven terminal dashboard.

%install
install -Dm0755 "$BINARY" %{buildroot}/usr/bin/monet
install -Dm0644 "$ROOT/LICENSE" %{buildroot}/usr/share/licenses/monet/LICENSE
install -Dm0644 "$ROOT/README.md" %{buildroot}/usr/share/doc/monet/README.md

%files
/usr/bin/monet
%license /usr/share/licenses/monet/LICENSE
%doc /usr/share/doc/monet/README.md
EOF
    rpmbuild -bb --quiet --target "$RPM_ARCH" --define "_topdir $rpm_top" "$rpm_top/SPECS/monet.spec"
    cp "$rpm_top/RPMS/$RPM_ARCH/monet-$rpm_version-1.$RPM_ARCH.rpm" "$OUT/monet-$VERSION-linux-$ARCH.rpm"
    printf '%s\n' "Wrote $OUT/monet-$VERSION-linux-$ARCH.rpm"
}

package_tar
if [ "$OS" = "linux" ]; then
    package_deb
    package_rpm
fi
