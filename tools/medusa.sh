source "$(dirname "$0")/env.sh"
BLENDER=$(ls "/c/Program Files/Blender Foundation"/*/blender.exe | tail -1)
out=$(cygpath -m "$WORK/medusa")
mkdir -p "$out"
if [ "$1" != place ]; then
	"$BLENDER" -b --factory-startup -P "$ROOT/tools/blender/medusa.py" -- "$out" "$@" > "$WORK/logs/blender_medusa" 2>&1
	grep "^BUILT" "$WORK/logs/blender_medusa" || { echo "FAILED, see $WORK/logs/blender_medusa"; exit 1; }
	if [ "$1" = look ]; then
		cd "$WORK/tool" && node sheet.mjs ../medusa/sheet.png 4 600 ../medusa/look_{0,1,2,3}.png
		echo "$out/sheet.png"
		exit
	fi
fi
"$BLENDER" -b --factory-startup -P "$ROOT/tools/blender/terrace.py" -- "$out" > "$WORK/logs/blender_terrace" 2>&1
grep "^BUILT" "$WORK/logs/blender_terrace" || { echo "FAILED, see $WORK/logs/blender_terrace"; exit 1; }
mkdir -p "$ROOT/game/assets/medusa"
if [ "$1" = place ]; then cp "$out/terrace.glb" "$ROOT/game/assets/medusa/"; else cp "$out"/*.glb "$ROOT/game/assets/medusa/"; fi
cd "$ROOT/game" && "$GODOT" --headless --path . --import > /dev/null 2>&1
