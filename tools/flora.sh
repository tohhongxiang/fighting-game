source "$(dirname "$0")/env.sh"
BLENDER=$(ls "/c/Program Files/Blender Foundation"/*/blender.exe | tail -1)
out="$ROOT/game/assets/flora"
mkdir -p "$out"
"$BLENDER" -b --factory-startup -P "$ROOT/tools/blender/flora.py" -- "$(cygpath -m "$out")" > "$WORK/logs/blender_flora" 2>&1
grep "^BUILT" "$WORK/logs/blender_flora" || { echo "FAILED, see $WORK/logs/blender_flora"; exit 1; }
cd "$ROOT/game" && timeout 300 "$GODOT" --headless --path . --import > /dev/null 2>&1
