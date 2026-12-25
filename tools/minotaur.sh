source "$(dirname "$0")/env.sh"
BLENDER=$(ls "/c/Program Files/Blender Foundation"/*/blender.exe | tail -1)
out=$(cygpath -m "$WORK/minotaur")
mkdir -p "$out"
"$BLENDER" -b --factory-startup -P "$ROOT/tools/blender/minotaur.py" -- "$out" "$@" > "$WORK/logs/blender_minotaur" 2>&1
grep "^BUILT" "$WORK/logs/blender_minotaur" || { echo "FAILED, see $WORK/logs/blender_minotaur"; grep -A6 "Traceback" "$WORK/logs/blender_minotaur"; tail -4 "$WORK/logs/blender_minotaur"; exit 1; }
"$BLENDER" -b --factory-startup -P "$ROOT/tools/blender/museum.py" -- "$out" "$1" > "$WORK/logs/blender_museum" 2>&1
grep "^BUILT" "$WORK/logs/blender_museum" || { echo "FAILED, see $WORK/logs/blender_museum"; tail -8 "$WORK/logs/blender_museum"; exit 1; }
if [ "$1" = look ]; then
	cd "$WORK/tool" && node sheet.mjs ../minotaur/sheet.png 4 480 ../minotaur/look_{front,play,side,back}.png
	echo "$out/sheet.png"
	exit
fi
mkdir -p "$ROOT/game/assets/minotaur"
cp "$out"/*.glb "$ROOT/game/assets/minotaur/"
cd "$ROOT/game" && "$GODOT" --headless --path . --import > /dev/null 2>&1
