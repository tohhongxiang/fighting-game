set -e
source "$(dirname "$0")/env.sh"
out="$WORK/out"
mkdir -p "$out"/{fx,talos,keres,city,hydra}
cd "$WORK/tool"
bun build parts.js --outfile bundle/parts.js > /dev/null
node fxfix.mjs "$out"
cp "$out/talos/talos.glb" "$ROOT/game/assets/talos/"
cp "$out/keres/wing.glb" "$ROOT/game/assets/keres/"
cp "$out/city/column.glb" "$ROOT/game/assets/city/"
mkdir -p "$ROOT/game/assets/hydra"
cp "$out"/hydra/*.glb "$ROOT/game/assets/hydra/"
cd "$ROOT/game"
"$GODOT" --headless --path . --import > /dev/null 2>&1
