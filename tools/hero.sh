source "$(dirname "$0")/env.sh"
BLENDER=$(ls "/c/Program Files/Blender Foundation"/*/blender.exe | tail -1)
out=$(cygpath -m "$WORK/hero")
mkdir -p "$out"
"$BLENDER" -b --factory-startup -P "$ROOT/tools/blender/hero.py" -- "$out" "$@" > "$WORK/logs/blender_hero" 2>&1
grep "^BUILT" "$WORK/logs/blender_hero" || { echo "FAILED, see $WORK/logs/blender_hero"; exit 1; }
if [ "$1" = look ]; then
	cd "$WORK/tool" && node sheet.mjs ../hero/sheet.png 4 480 ../hero/look_{front,quarter,side,back}.png
	echo "$out/sheet.png"
	exit
fi
cp "$out/hero.glb" "$ROOT/game/assets/hero/"
cd "$ROOT/game" && "$GODOT" --headless --path . --import > /dev/null 2>&1
