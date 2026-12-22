source "$(dirname "$0")/env.sh"
BLENDER=$(ls "/c/Program Files/Blender Foundation"/*/blender.exe | tail -1)
out=$(cygpath -m "$WORK/hydra")
mkdir -p "$out"
for part in ${@:-Trunk Fang Marsh Flame Crown}; do
	"$BLENDER" -b --factory-startup -P "$ROOT/tools/blender/build.py" -- "$part" "$out" > "$WORK/logs/blender_$part" 2>&1 &
done
wait
grep -h "BUILT\|Error" "$WORK"/logs/blender_*
cp "$out"/*.glb "$out"/*.png "$ROOT/game/assets/hydra/"
cd "$ROOT/game" && "$GODOT" --headless --path . --import > /dev/null 2>&1
