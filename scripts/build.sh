#!/bin/sh
# Monta dist/Baú.app, assinado.
set -e
cd "$(dirname "$0")/.."
# O actool roda num serviço que não segue a pasta atual: os caminhos dele vão absolutos.
# Para distribuir, a assinatura precisa do carimbo de hora (scripts/publicar.sh liga).
TIMESTAMP="${TIMESTAMP:-}"
VERSION="${VERSION:-0.1.0}"
IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning | grep 'Apple Development' | grep -v REVOKED | head -1 | awk '{print $2}')}"
swift build -c release
BIN="$(swift build -c release --show-bin-path)"
rm -rf dist
APP="dist/Baú.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
xcrun actool "$PWD/icons/Bau.icon" --compile "$PWD/$APP/Contents/Resources" --app-icon Bau \
    --platform macosx --minimum-deployment-target 26.0 --output-partial-info-plist "$BIN/Bau-icone.plist" --errors >/dev/null
cp "$BIN/Bau" "$APP/Contents/MacOS/Bau"
strip -x "$APP/Contents/MacOS/Bau"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Bau</string>
<key>CFBundleIdentifier</key><string>dev.mikaeldavid.bau</string>
<key>CFBundleName</key><string>Baú</string>
<key>CFBundleIconName</key><string>Bau</string>
<key>CFBundleIconFile</key><string>Bau</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>LSUIElement</key><true/>
<key>NSPhotoLibraryUsageDescription</key><string>O Baú lê suas fotos e vídeos para guardar uma cópia no seu servidor. Só apaga do Mac quando você mandar, na tela de limpeza.</string>
<key>NSLocalNetworkUsageDescription</key><string>O Baú fala com o servidor de fotos que você informou, quando ele está na sua rede.</string>
<key>NSAppTransportSecurity</key><dict><key>NSAllowsLocalNetworking</key><true/></dict>
</dict></plist>
PLIST
# shellcheck disable=SC2086
codesign --force --options runtime $TIMESTAMP --entitlements scripts/bau.entitlements --sign "${IDENTITY:--}" "$APP"
du -sh "$APP"
