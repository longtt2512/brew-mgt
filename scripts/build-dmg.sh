#!/bin/bash
# Build BrewDock.app + BrewDock.dmg
# Usage: ./scripts/build-dmg.sh [version]
#
# Output:  dist/BrewDock.app
#          dist/BrewDock.dmg

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-1.0}"
APP_NAME="BrewDock"
BUNDLE_ID="com.brewdock.app"

DIST_DIR="$REPO_ROOT/dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"
DMG_PATH="$DIST_DIR/$APP_NAME-$VERSION.dmg"
BINARY_SRC="$REPO_ROOT/.build/release/$APP_NAME"

# ── 1. Clean dist ──────────────────────────────────────────────────────────────
echo "→ Cleaning dist/"
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"

# ── 2. Release build ───────────────────────────────────────────────────────────
echo "→ Building release binary…"
cd "$REPO_ROOT"
swift build -c release 2>&1 | grep -v "^Build system" || true
echo "   Binary: $BINARY_SRC ($(du -sh "$BINARY_SRC" | cut -f1))"

# ── 3. Assemble .app bundle ────────────────────────────────────────────────────
echo "→ Assembling $APP_NAME.app…"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

# Copy binary
cp "$BINARY_SRC" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

# Info.plist
cat > "$APP_BUNDLE/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>              <string>${APP_NAME}</string>
    <key>CFBundleDisplayName</key>       <string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key>        <string>${BUNDLE_ID}</string>
    <key>CFBundleVersion</key>           <string>${VERSION}</string>
    <key>CFBundleShortVersionString</key><string>${VERSION}</string>
    <key>CFBundleExecutable</key>        <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>       <string>APPL</string>
    <key>CFBundleDevelopmentRegion</key> <string>en</string>
    <key>NSPrincipalClass</key>          <string>NSApplication</string>
    <key>LSMinimumSystemVersion</key>    <string>14.0</string>
    <key>NSHighResolutionCapable</key>   <true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key> <true/>
    <key>LSUIElement</key>               <false/>
    <key>NSHumanReadableCopyright</key>  <string>Copyright © 2026 BrewDock</string>
</dict>
</plist>
PLIST

# PkgInfo (required for macOS app recognition)
printf 'APPL????' > "$APP_BUNDLE/Contents/PkgInfo"

# ── 4. App icon ────────────────────────────────────────────────────────────────
# Generate a simple icon from SF Symbol using system tools
if command -v python3 &>/dev/null; then
    python3 - "$APP_BUNDLE/Contents/Resources" <<'PYEOF'
import struct, sys, zlib, os

# Minimal 1024x1024 PNG: teal circle with a coffee cup shape
# We use a pre-generated tiny icon encoded in base64
import base64

# 512px brew-colored icon (simple circle, generated procedurally)
def make_png(size=512):
    """Create a simple teal circle PNG for BrewDock."""
    # Raw RGBA pixels
    data = []
    cx, cy, r = size // 2, size // 2, int(size * 0.44)
    for y in range(size):
        row = []
        for x in range(size):
            dx, dy = x - cx, y - cy
            dist = (dx*dx + dy*dy) ** 0.5
            if dist <= r:
                # Teal fill: #0EA5A0
                alpha = min(255, int(255 * (1 - max(0, dist - (r - 2)) / 2)))
                row += [14, 165, 160, alpha]
            else:
                row += [0, 0, 0, 0]
        data.append(bytes(row))

    def zlib_compress(data):
        return zlib.compress(data, 9)

    def make_chunk(name, data):
        crc = zlib.crc32(name + data) & 0xFFFFFFFF
        return struct.pack('>I', len(data)) + name + data + struct.pack('>I', crc)

    raw = b''
    for row in data:
        raw += b'\x00' + row   # filter type 0

    png  = b'\x89PNG\r\n\x1a\n'
    png += make_chunk(b'IHDR', struct.pack('>IIBBBBB', size, size, 8, 6, 0, 0, 0))
    png += make_chunk(b'IDAT', zlib_compress(raw))
    png += make_chunk(b'IEND', b'')
    return png

resources_dir = sys.argv[1]
iconset = os.path.join(resources_dir, 'AppIcon.iconset')
os.makedirs(iconset, exist_ok=True)

for sz in [16, 32, 64, 128, 256, 512]:
    png = make_png(sz)
    with open(os.path.join(iconset, f'icon_{sz}x{sz}.png'), 'wb') as f:
        f.write(png)
    png2 = make_png(sz * 2)
    with open(os.path.join(iconset, f'icon_{sz}x{sz}@2x.png'), 'wb') as f:
        f.write(png2)
PYEOF

    if command -v iconutil &>/dev/null; then
        iconutil -c icns "$APP_BUNDLE/Contents/Resources/AppIcon.iconset" \
                 -o "$APP_BUNDLE/Contents/Resources/AppIcon.icns" 2>/dev/null && \
        rm -rf "$APP_BUNDLE/Contents/Resources/AppIcon.iconset" && \
        # Add icon reference to Info.plist
        /usr/libexec/PlistBuddy -c \
            "Add :CFBundleIconFile string AppIcon" \
            "$APP_BUNDLE/Contents/Info.plist" 2>/dev/null || true
        echo "   Icon: AppIcon.icns generated"
    fi
fi

# ── 5. Ad-hoc code sign ────────────────────────────────────────────────────────
echo "→ Code signing (ad-hoc)…"
xattr -cr "$APP_BUNDLE"
codesign --force --deep --sign - "$APP_BUNDLE" 2>&1
codesign -vv "$APP_BUNDLE" 2>&1 | grep -E "valid|signed|Authority" || true

# ── 6. Build DMG ───────────────────────────────────────────────────────────────
echo "→ Building DMG…"

STAGING=$(mktemp -d)
cp -r "$APP_BUNDLE"   "$STAGING/$APP_NAME.app"
ln -s /Applications   "$STAGING/Applications"

hdiutil create \
    -volname "$APP_NAME $VERSION" \
    -srcfolder "$STAGING" \
    -ov \
    -format UDZO \
    -fs HFS+ \
    "$DMG_PATH" 2>&1 | grep -v "^hdiutil:"

rm -rf "$STAGING"

# ── 7. Summary ─────────────────────────────────────────────────────────────────
DMG_SIZE=$(du -sh "$DMG_PATH" | cut -f1)
echo ""
echo "✅  Build complete!"
echo ""
echo "   App bundle : $APP_BUNDLE"
echo "   DMG        : $DMG_PATH  ($DMG_SIZE)"
echo ""
echo "   To install:"
echo "     open \"$DMG_PATH\""
echo "   Then drag BrewDock.app → Applications."
echo ""
echo "   Or install directly:"
echo "     cp -r \"$APP_BUNDLE\" /Applications/"
