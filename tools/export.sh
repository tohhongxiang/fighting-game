set -e
source "$(dirname "$0")/env.sh"
out="$WORK/out"
mkdir -p "$out"/{fx,talos,keres,city,hydra}
cd "$WORK/tool"
bun build parts.js --outfile bundle/parts.js > /dev/null
node fxfix.mjs "$out"
cp "$out/talos/talos.glb" "$ROOT/game/assets/talos/"
node decals.mjs "$ROOT/game/assets/city/decals"
cp "$out/keres/wing.glb" "$ROOT/game/assets/keres/"
cp "$out/city/column.glb" "$out/city/street_bits.glb" "$out/city/clutter.glb" "$ROOT/game/assets/city/"
cp "$out/hydra/suburb.glb" "$ROOT/game/assets/hydra/"
cd "$ROOT/game"
"$GODOT" --headless --path . --import > /dev/null 2>&1
