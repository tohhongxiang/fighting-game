source "$(dirname "$0")/env.sh"
BLENDER=$(ls "/c/Program Files/Blender Foundation"/*/blender.exe | tail -1)
"$BLENDER" -b --factory-startup -P "$ROOT/tools/blender/scars.py" -- "$(cygpath -m "$ROOT/game/assets/fx/marks")" > "$WORK/logs/blender_fx" 2>&1
grep "^BUILT" "$WORK/logs/blender_fx" || { echo "FAILED, see $WORK/logs/blender_fx"; tail -8 "$WORK/logs/blender_fx"; exit 1; }
cd "$ROOT/game" && "$GODOT" --headless --path . --import > /dev/null 2>&1
