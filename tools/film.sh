source "$(dirname "$0")/env.sh"
scene=$1
out="$WORK/film/$scene"
rm -rf "$out"
mkdir -p "$out"
stage
cd "$STAGE"
script=shots
[ -n "$HYDRA" ] && script=shots_hydra
[ -n "$BOSS" ] && script=shots_$BOSS
[ -n "$HERO" ] && script=shots_hero
timeout 180 "$GODOT" $SIDE --path . --resolution 1600x900 -s tests/$script.gd -- "$(cygpath -m "$out")" "$scene" 2>&1 | grep -A5 "SCRIPT ERROR\|SHADER ERROR" | head -24
cd "$WORK/tool"
node sheet.mjs "../film/$scene/sheet.png" "${2:-3}" "${3:-640}" $(ls -v "../film/$scene/${scene}"_*.png)
cygpath -m "$out/sheet.png"
