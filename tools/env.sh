ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK="$ROOT/.work"
GODOT=$(ls ~/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/*console*.exe | head -1)
mkdir -p "$WORK/tool/bundle" "$WORK/film" "$WORK/logs" "$WORK/shots2"
cp "$ROOT"/tools/assets/*.{js,mjs,json} "$ROOT/tools/sheet.mjs" "$WORK/tool/"
[ -d "$WORK/tool/node_modules/three" ] || (cd "$WORK/tool" && bun add three puppeteer-core >/dev/null 2>&1)
