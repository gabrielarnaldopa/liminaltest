#!/bin/bash
# Prueba Kuolki en el simulador de iPhone: compila, abre cada pantalla y saca capturas.
# Uso (en un Mac con Xcode): abre Terminal en esta carpeta y escribe:  bash probar-simulador.sh
# Al terminar, abre capturas/index.html para ver todas las pantallas juntas.
set -uo pipefail
cd "$(dirname "$0")"

XC=$(ls -d /Applications/Xcode_26*.app /Applications/Xcode-26*.app 2>/dev/null | sort -V | tail -1)
[ -n "$XC" ] && export DEVELOPER_DIR="$XC/Contents/Developer"
echo "Usando: $(xcodebuild -version | head -1)"

OUT=capturas
rm -rf "$OUT" build/sim
mkdir -p "$OUT"
FALLAS=0

echo "1/4 Compilando para el simulador (unos minutos)…"
xcodebuild -project Liminal.xcodeproj -target Liminal -configuration Debug -sdk iphonesimulator \
  CODE_SIGNING_ALLOWED=NO SYMROOT="$PWD/build/sim" build > "$OUT/compilacion.log" 2>&1
APP=build/sim/Debug-iphonesimulator/Liminal.app
if [ ! -d "$APP" ]; then
  echo "No compiló. Errores:"
  grep -E "error:" "$OUT/compilacion.log" | sort -u | head -60
  echo "El detalle completo está en $OUT/compilacion.log"
  exit 1
fi
grep -E "warning:" "$OUT/compilacion.log" | grep -v "appintentsmetadataprocessor" | sort -u > "$OUT/avisos.txt"
echo "   Compiló. Avisos del compilador: $(wc -l < "$OUT/avisos.txt" | tr -d ' ') (en $OUT/avisos.txt)"

echo "2/4 Abriendo un iPhone en el simulador…"
LIST=$(xcrun simctl list devices available)
UDID=$(echo "$LIST" | grep -E "^ +iPhone [0-9]+ Pro \(" | tail -1 | grep -oE "[0-9A-F]{8}-([0-9A-F]{4}-){3}[0-9A-F]{12}")
[ -z "$UDID" ] && UDID=$(echo "$LIST" | grep -E "^ +iPhone" | tail -1 | grep -oE "[0-9A-F]{8}-([0-9A-F]{4}-){3}[0-9A-F]{12}")
[ -z "$UDID" ] && { echo "No hay simuladores de iPhone. Instálalos en Xcode › Settings › Components."; exit 1; }
NAME=$(echo "$LIST" | grep "$UDID" | sed -E 's/^ +//; s/ \(.*//')
echo "   $NAME"
xcrun simctl boot "$UDID" 2>/dev/null
xcrun simctl bootstatus "$UDID" -b > /dev/null
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 2>/dev/null
xcrun simctl ui "$UDID" appearance light 2>/dev/null
xcrun simctl ui "$UDID" content_size large 2>/dev/null

BUNDLE=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$APP/Info.plist")
xcrun simctl uninstall "$UDID" "$BUNDLE" 2>/dev/null
xcrun simctl install "$UDID" "$APP" || { echo "No se pudo instalar en el simulador."; exit 1; }

vivo() { xcrun simctl spawn "$UDID" launchctl list 2>/dev/null | grep -q "UIKitApplication:$BUNDLE"; }
abrir() {  # abre la app desde cero (ya con la sesión de prueba) y, si hace falta, un enlace liminal://
  xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null
  xcrun simctl launch "$UDID" "$BUNDLE" --kuolki-prueba > /dev/null || { echo "   ✗ no abrió"; FALLAS=$((FALLAS+1)); return 1; }
  sleep 3
  if [ -n "${1:-}" ]; then xcrun simctl openurl "$UDID" "$1"; sleep 2.5; fi
}
foto() {  # captura y revisa que la app siga abierta
  if vivo; then
    xcrun simctl io "$UDID" screenshot "$OUT/$1.png" > /dev/null 2>&1
    echo "   ✓ $1"
  else
    echo "   ✗ $1: la app se cerró sola"
    FALLAS=$((FALLAS+1))
  fi
}

N=0
paso() {  # paso NOMBRE [ENLACE]: abre, espera y captura con un número en orden
  N=$((N+1))
  abrir "${2:-}" && foto "$(printf %02d $N)-$1"
}

echo "3/4 Recorriendo las pantallas…"
paso inicio
paso chat-nuevo "liminal://new"
paso ajustes "liminal://ajustes"
for p in general apariencia modelos navegacion voz memoria conectores privacidad plan puntos cuenta; do
  paso "ajustes-$p" "liminal://ajustes/$p"
done

echo "   Tema oscuro…"
xcrun simctl ui "$UDID" appearance dark 2>/dev/null
paso oscuro-inicio
for p in apariencia conectores plan; do paso "oscuro-$p" "liminal://ajustes/$p"; done
xcrun simctl ui "$UDID" appearance light 2>/dev/null

echo "   Letra muy grande (accesibilidad)…"
xcrun simctl ui "$UDID" content_size accessibility-extra-large 2>/dev/null
for p in general plan conectores; do paso "letra-grande-$p" "liminal://ajustes/$p"; done
xcrun simctl ui "$UDID" content_size large 2>/dev/null
xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null

echo "4/4 Revisando cierres inesperados…"
CRASH=$(ls -t ~/Library/Logs/DiagnosticReports/ 2>/dev/null | grep -i -E "^Liminal" | head -5)
if [ -n "$CRASH" ]; then
  for f in $CRASH; do cp ~/Library/Logs/DiagnosticReports/"$f" "$OUT/"; done
  echo "   Hay reportes de cierre: los copié en $OUT"
  FALLAS=$((FALLAS+1))
else
  echo "   Ninguno."
fi

# Una página con todas las capturas, para revisarlas de un vistazo.
{
  echo '<!doctype html><meta charset="utf-8"><title>Kuolki en el simulador</title>'
  echo '<style>body{font:15px -apple-system,system-ui,sans-serif;background:#f2f2f7;margin:24px}h1{font-size:20px}div{display:flex;flex-wrap:wrap;gap:18px}figure{margin:0;background:#fff;border-radius:16px;padding:10px;box-shadow:0 1px 3px #0002}img{width:260px;border-radius:10px;display:block}figcaption{font-size:13px;color:#666;margin-top:6px}</style>'
  echo "<h1>Kuolki · $NAME · $(date '+%d/%m/%Y %H:%M')</h1><div>"
  for f in "$OUT"/*.png; do b=$(basename "$f"); echo "<figure><img src=\"$b\"><figcaption>${b%.png}</figcaption></figure>"; done
  echo '</div>'
} > "$OUT/index.html"

if [ "$FALLAS" -gt 0 ]; then
  echo "Terminó con $FALLAS problema(s). Revisa $OUT/index.html y los reportes."
  exit 1
fi
echo "Listo: todo abrió sin cerrarse. Mira las pantallas en $OUT/index.html"
