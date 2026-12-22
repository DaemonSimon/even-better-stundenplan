#!/usr/bin/env bash
# Baut ein Linux-Release (x64) von Better Stundenplan:
#   build/linux-release/better_stundenplan-<version>-linux-x64.tar.gz
#   build/linux-release/better-stundenplan_<version>_amd64.deb
#   build/linux-release/SHA256SUMS.txt
#
# Aufruf aus dem Projektverzeichnis:  linux/packaging/build-release.sh
#                       (optional:    DEB_REVISION=2 linux/packaging/build-release.sh)
set -euo pipefail

cd "$(dirname "$0")/../.."
ROOT=$PWD

APP_ID="de.betterstundenplan.better_stundenplan"
PKG="better-stundenplan"
VERSION=$(grep '^version:' pubspec.yaml | sed 's/version: //; s/+.*//')
# Optionale Paket-Revision (z. B. DEB_REVISION=2 -> 1.5.9-2), wenn sich nur
# das Paket ändert, nicht die App-Version aus der pubspec.yaml.
if [[ -n "${DEB_REVISION:-}" ]]; then
  VERSION="$VERSION-$DEB_REVISION"
fi
OUT="$ROOT/build/linux-release"
BUNDLE="$ROOT/build/linux/x64/release/bundle"

echo "==> Better Stundenplan $VERSION für Linux bauen"
flutter build linux --release

rm -rf "$OUT"
mkdir -p "$OUT"

desktop_entry() { # $1 = Exec-Pfad
  cat <<EOF
[Desktop Entry]
Type=Application
Name=Better Stundenplan
Comment=Client für den Virtuellen Stundenplan
Exec=$1
Icon=$PKG
Terminal=false
Categories=Education;Office;
StartupWMClass=$APP_ID
EOF
}

# --- tar.gz ---------------------------------------------------------------
echo "==> tar.gz"
TAR_NAME="better_stundenplan-$VERSION-linux-x64"
TAR_DIR="$OUT/$TAR_NAME"
mkdir -p "$TAR_DIR"
cp -r "$BUNDLE/." "$TAR_DIR/"
cp linux/packaging/$PKG.png "$TAR_DIR/$PKG.png"
cat > "$TAR_DIR/install.sh" <<'EOF'
#!/usr/bin/env bash
# Installiert Better Stundenplan für den aktuellen Benutzer (ohne root).
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/.local/opt/better-stundenplan"
rm -rf "$DEST" && mkdir -p "$DEST" "$HOME/.local/bin" \
  "$HOME/.local/share/applications" "$HOME/.local/share/icons/hicolor/256x256/apps"
cp -r "$SRC/better_stundenplan" "$SRC/data" "$SRC/lib" "$DEST/"
ln -sf "$DEST/better_stundenplan" "$HOME/.local/bin/better-stundenplan"
cp "$SRC/better-stundenplan.png" "$HOME/.local/share/icons/hicolor/256x256/apps/"
sed "s|@EXEC@|$DEST/better_stundenplan|" "$SRC/better-stundenplan.desktop.in" \
  > "$HOME/.local/share/applications/de.betterstundenplan.better_stundenplan.desktop"
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
echo "Installiert nach $DEST"
EOF
chmod +x "$TAR_DIR/install.sh"
desktop_entry "@EXEC@" > "$TAR_DIR/$PKG.desktop.in"
tar -C "$OUT" -czf "$OUT/$TAR_NAME.tar.gz" "$TAR_NAME"
rm -rf "$TAR_DIR"

# --- .deb -----------------------------------------------------------------
echo "==> .deb"
DEB_ROOT="$OUT/deb"
mkdir -p "$DEB_ROOT/DEBIAN" "$DEB_ROOT/opt/$PKG" "$DEB_ROOT/usr/bin" \
  "$DEB_ROOT/usr/share/applications" \
  "$DEB_ROOT/usr/share/icons/hicolor/256x256/apps"
cp -r "$BUNDLE/." "$DEB_ROOT/opt/$PKG/"
ln -s "/opt/$PKG/better_stundenplan" "$DEB_ROOT/usr/bin/$PKG"
cp linux/packaging/$PKG.png "$DEB_ROOT/usr/share/icons/hicolor/256x256/apps/$PKG.png"
desktop_entry "/opt/$PKG/better_stundenplan" \
  > "$DEB_ROOT/usr/share/applications/$APP_ID.desktop"
SIZE=$(du -sk "$DEB_ROOT" | cut -f1)
cat > "$DEB_ROOT/DEBIAN/control" <<EOF
Package: $PKG
Version: $VERSION
Section: education
Priority: optional
Architecture: amd64
Installed-Size: $SIZE
Depends: libgtk-3-0t64 | libgtk-3-0, libglib2.0-0t64 | libglib2.0-0, libsecret-1-0, libepoxy0, libfontconfig1, libstdc++6, libc6
Recommends: libwebkit2gtk-4.1-0
Maintainer: Better Stundenplan <noreply@localhost>
Homepage: https://github.com/DaemonSimon/even-better-stundenplan
Description: Client für den Virtuellen Stundenplan
 Stundenplan, Vertretungen, Hausaufgaben und IServ-Aufgaben
 in einer übersichtlichen App.
EOF
find "$DEB_ROOT" -type d -exec chmod 755 {} +
find "$DEB_ROOT" -type f -exec chmod go-w {} +
dpkg-deb --root-owner-group --build "$DEB_ROOT" "$OUT/${PKG}_${VERSION}_amd64.deb" >/dev/null
rm -rf "$DEB_ROOT"

# --- Prüfsummen -------------------------------------------------------------
(cd "$OUT" && sha256sum *.tar.gz *.deb > SHA256SUMS.txt)
echo "==> Fertig:"
ls -lh "$OUT"
