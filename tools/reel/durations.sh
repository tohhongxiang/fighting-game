# usage: durations.sh <before|after>  prints each clip with its length, and flags short ones
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ff="$here/../../.work/tool/node_modules/ffmpeg-static/ffmpeg.exe"
for f in "$here/../../.work/reel/$1"/*.mp4; do
	d=$("$ff" -hide_banner -i "$f" 2>&1 | grep -o "Duration: [0-9:.]*" | cut -d' ' -f2)
	s=$(echo "$d" | awk -F: '{print $1*3600+$2*60+$3}')
	flag=""
	awk "BEGIN{exit !($s < 2.0)}" && flag="  <-- SHORT"
	echo "$(basename "$f") $s$flag"
done
