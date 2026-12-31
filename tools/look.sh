# usage: look.sh <throw|tail> <boss or attack> <view> <every n frames> <from frame>   makes one sheet of pictures
source "$(dirname "$0")/env.sh"
probe=$1
shift
o="$WORK/film/probe_$1_$2"; mkdir -p "$o"
cp "$ROOT/tools/probe_$probe.gd" "$ROOT/game/tests/zz_probe.gd"
stage
cd "$STAGE"
timeout 120 "$GODOT" $SIDE --path . --resolution 960x600 -s tests/zz_probe.gd -- "$(cygpath -m "$o")" $1 $2 $3 $4 2>&1 | grep -A5 "SCRIPT ERROR" | head -24
rm "$ROOT/game/tests/zz_probe.gd" ; rm -f "$ROOT/game/tests/zz_probe.gd.uid"
"$WORK/tool/node_modules/ffmpeg-static/ffmpeg.exe" -y -loglevel error -i "$(cygpath -m "$o")/p_%02d.png" -vf "scale=640:-2,tile=4x4" -frames:v 1 "$(cygpath -m "$o").png"
cygpath -m "$o.png"
