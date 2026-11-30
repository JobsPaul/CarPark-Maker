#!/usr/bin/env bash
# Build an .rpm from the current checkout.
# Usage: packaging/make-rpm.sh [version] [output-dir]; requires rpmbuild.
set -euo pipefail
VERSION="${1:-1.1.15}"
OUT="${2:-dist}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RPMBUILD="$HOME/rpmbuild"

mkdir -p "$RPMBUILD"/{BUILD,RPMS,SOURCES,SPECS,SRPMS} "$OUT"
TARBALL="$RPMBUILD/SOURCES/carpark-maker-$VERSION.tar.gz"
tar -C "$ROOT" --exclude=.git --exclude=work --exclude=node_modules \
  --exclude=tools/keys --exclude=tools/framework --exclude=.sdk \
  --exclude=tools/zipalign --exclude=tools/zipalign.exe \
  --exclude=tools/apksigner.jar --exclude=tools/lib64 \
  --exclude='*.keystore' --exclude='*.p12' \
  --transform "s,^,carpark-maker-$VERSION/," -czf "$TARBALL" .

cat > "$RPMBUILD/SPECS/carpark-maker.spec" <<EOF
Name:           carpark-maker
Version:        $VERSION
Release:        1%{?dist}
Summary:        Prepare an APK or XAPK for Android Auto
License:        GPL-3.0-only
BuildArch:      noarch
Requires:       nodejs >= 18, java-17-openjdk-headless, unzip, curl
Recommends:     android-tools

%description
Local web app that patches an APK/XAPK manifest, rebuilds and re-signs it
so Android Auto can offer it while parked (or as navigation).

%install
mkdir -p %{buildroot}/opt/carpark-maker %{buildroot}/usr/bin
tar -xzf $TARBALL -C %{buildroot}/opt/carpark-maker --strip-components=1
cat > %{buildroot}/usr/bin/carpark-maker <<'BIN'
#!/bin/sh
exec /usr/bin/node /opt/carpark-maker/server.js "\$@"
BIN
chmod 755 %{buildroot}/usr/bin/carpark-maker

%files
/opt/carpark-maker
/usr/bin/carpark-maker

%post
echo "[aam] run /opt/carpark-maker/install.sh once to fetch Android build-tools (zipalign/apksigner)."
EOF

rpmbuild -ba "$RPMBUILD/SPECS/carpark-maker.spec"
cp "$RPMBUILD"/RPMS/noarch/carpark-maker-*.rpm "$OUT/"
echo "wrote $OUT/"
ls "$OUT"/carpark-maker-*.rpm
