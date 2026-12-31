ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK="$ROOT/.work"
GODOT=$(ls ~/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/*console*.exe | head -1)
mkdir -p "$WORK/tool/bundle" "$WORK/film" "$WORK/logs" "$WORK/shots2"
cp "$ROOT"/tools/assets/*.{js,mjs,json} "$ROOT/tools/sheet.mjs" "$WORK/tool/"
[ -d "$WORK/tool/node_modules/three" ] || (cd "$WORK/tool" && bun add three puppeteer-core >/dev/null 2>&1)
SIDE="--audio-driver Dummy --screen 1"
# Windows for pictures run from a copy of the game, on the second screen, with no sound and without the keyboard focus.
stage() {
	STAGE="$WORK/stage"
	robocopy "$(cygpath -w "$ROOT/game")" "$(cygpath -w "$STAGE")" //MIR //XF override.cfg //NFL //NDL //NJH //NJS //NP //R:1 //W:1 //MT:8 > /dev/null
	printf '[display]\nwindow/size/no_focus=true\n' > "$STAGE/override.cfg"
}
