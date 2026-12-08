#!/bin/bash
# Compila Kuolki.ipa sin firmar en tu Mac (AltServer la firma con tu Apple ID).
# Uso: abre Terminal en esta carpeta y escribe:  bash compilar-ipa.sh
set -e
cd "$(dirname "$0")"

# Xcode 26 da el Liquid Glass real; con Xcode 16 compila igual, con cristal esmerilado.
XC=$(ls -d /Applications/Xcode_26*.app /Applications/Xcode-26*.app 2>/dev/null | sort -V | tail -1)
[ -n "$XC" ] && export DEVELOPER_DIR="$XC/Contents/Developer"
echo "Usando: $(xcodebuild -version | head -1)"

rm -rf build Payload Kuolki.ipa
xcodebuild -project Kuolki.xcodeproj -target Kuolki -configuration Release \
  -sdk iphoneos \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  build | grep -E "error:|BUILD (SUCCEEDED|FAILED)" || true

APP=build/Release-iphoneos/Kuolki.app
[ -d "$APP" ] || { echo "No se compiló. Abre el proyecto en Xcode para ver el error."; exit 1; }
[ -d "$APP/PlugIns/KuolkiWidgets.appex" ] || { echo "Falta KuolkiWidgets.appex"; exit 1; }
[ -n "$(find "$APP" -name 'BricolageGrotesque-Regular.ttf' -print -quit)" ] || { echo "Falta la fuente Bricolage (carpeta Kuolki/Fonts)"; exit 1; }

# Deja dentro de la app el permiso del App Group (lo comparten la app y los widgets),
# para que AltServer lo registre al firmarla con tu Apple ID.
codesign --force --sign - --entitlements Config/KuolkiWidgets.entitlements "$APP/PlugIns/KuolkiWidgets.appex" \
  && ([ ! -d "$APP/PlugIns/KuolkiShareExtension.appex" ] || codesign --force --sign - --entitlements Config/KuolkiShare.entitlements "$APP/PlugIns/KuolkiShareExtension.appex") \
  && codesign --force --sign - --entitlements Config/Kuolki.entitlements "$APP" \
  || echo "Aviso: no se pudo marcar el App Group; los widgets funcionarán pero sin tus datos."

mkdir Payload && cp -R "$APP" Payload/
zip -qry Kuolki.ipa Payload && rm -rf Payload
echo "Listo: $(pwd)/Kuolki.ipa ($(du -h Kuolki.ipa | cut -f1))"
