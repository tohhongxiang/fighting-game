# usage: reel.sh <before|after> <beat>   env: SHEET=1 EVERY FRAMES PACE FURY HEALTH
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../.." && pwd)"
source "$root/tools/env.sh"
[ -d "$WORK/tool/node_modules/ffmpeg-static" ] || (cd "$WORK/tool" && bun add ffmpeg-static >/dev/null 2>&1)
game="$root/game"
[ "$1" = before ] && game="$root/.work/before/game"
cp "$here/reel.gd" "$game/tests/zz_reel.gd"
out="$root/.work/reel/$1"
mkdir -p "$out"
ff="$root/.work/tool/node_modules/ffmpeg-static/ffmpeg.exe"
if [ -n "$SHEET" ]; then
	dir="$out/sheet_$2"
	rm -rf "$dir"; mkdir -p "$dir"
	SHEET="$(cygpath -m "$dir")" timeout 400 "$GODOT" --path "$(cygpath -m "$game")" --resolution 1280x720 -s tests/zz_reel.gd -- "$2" 2>&1 | grep -A6 "SCRIPT ERROR\|SHADER ERROR" | head -30
	"$ff" -y -loglevel error -i "$(cygpath -m "$dir")/f_%03d.png" -vf "scale=640:-2,tile=${COLS:-4}x${ROWS:-6}" -frames:v 1 "$(cygpath -m "$out")/sheet_$2.png"
	cygpath -m "$out/sheet_$2.png"
else
	movie="$(cygpath -m "$out/$2")"
	timeout 1500 "$GODOT" --path "$(cygpath -m "$game")" --resolution 1600x900 --fixed-fps 60 --write-movie "$movie.avi" -s tests/zz_reel.gd -- "$2" 2>&1 | grep -A6 "SCRIPT ERROR\|SHADER ERROR" | head -30
	"$ff" -y -loglevel error -i "$movie.avi" -c:v libx264 -crf 16 -preset fast -pix_fmt yuv420p -c:a aac -b:a 160k "$movie.mp4" && rm "$movie.avi"
	echo "$movie.mp4"
fi
