source "$(dirname "$0")/env.sh"
BLENDER=$(ls "/c/Program Files/Blender Foundation"/*/blender.exe | tail -1)
out=$(cygpath -m "$WORK/hydra")
parts=${@:-Trunk Body Fire Cold Lightning Acid Poison Crown}
rm -rf "$out" "$WORK"/logs/blender_*
mkdir -p "$out"
for part in $parts; do
	"$BLENDER" -b --factory-startup -P "$ROOT/tools/blender/build.py" -- "$part" "$out" > "$WORK/logs/blender_$part" 2>&1 &
done
wait
for part in $parts; do
	grep "^BUILT" "$WORK/logs/blender_$part" || { echo "FAILED: $part, see $WORK/logs/blender_$part"; exit 1; }
done
cp "$out"/*.glb "$ROOT/game/assets/hydra/"
cd "$ROOT/game" && "$GODOT" --headless --path . --import > /dev/null 2>&1
