# usage: compose.sh wipe <before.mp4> <after.mp4> <caption> <out.mp4>
#        compose.sh pair <before.mp4> <after.mp4> <caption> <out.mp4>
#        compose.sh solo <clip.mp4> <caption> <out.mp4>
#        compose.sh card <title> <subtitle> <seconds> <out.mp4>
#        compose.sh join <out.mp4> <part1.mp4> <part2.mp4> ...
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../.." && pwd)"
ff="$root/.work/tool/node_modules/ffmpeg-static/ffmpeg.exe"
mkdir -p "$root/.work/reel"
cd "$root/.work/reel"
cp "$root/game/assets/fonts/BarlowCondensed-SemiBold.ttf" text.ttf
cp "$root/game/assets/fonts/Cinzel.ttf" title.ttf
enc="-c:v libx264 -crf 18 -preset veryfast -pix_fmt yuv420p -r 60 -c:a aac -b:a 160k -ar 48000 -ac 2"
esc() { printf '%s' "$1" | sed "s/'/\xE2\x80\x99/g; s/:/\\\\:/g; s/,/\\\\,/g; s/%/\\\\%/g"; }
label() { echo "drawtext=fontfile=text.ttf:text='$(esc "$1")':fontsize=$2:fontcolor=$5:borderw=4:bordercolor=0x0e0b1a:x=$3:y=$4"; }
tagy=${TAGY:-50}
caption() {
	if [ -n "$TOP" ]; then
		echo "$(label "$1" 44 60 "$((tagy + 70))" white):enable='lt(t,3.5)'"
	else
		label "$1" 54 "(w-text_w)/2" "h-110" white
	fi
}
mode=$1
shift
case $mode in
wipe)
	at=${AT:-1.2}
	span=${FOR:-3.2}
	until=$(awk "BEGIN{print $at+$span-0.2}")
	from=$(awk "BEGIN{print $at+0.2}")
	cap=$(caption "$3")
	"$ff" -y -loglevel error -ss 0.1 -i "$1" -ss 0.1 -i "$2" -filter_complex "
		[0:v]scale=1920:1080,fps=60,format=yuv420p,settb=AVTB[a];[1:v]scale=1920:1080,fps=60,format=yuv420p,trim=start=$at,setpts=PTS-STARTPTS,settb=AVTB[b];
		[a][b]xfade=transition=wipeleft:duration=$span:offset=$at[v0];
		[v0]$(label BEFORE 44 60 $tagy 0xc3c8d8):enable='lt(t,$until)',$(label AFTER 44 "w-text_w-60" $tagy 0x7ff4ff):enable='gt(t,$from)',$cap[v]" -map "[v]" -map 1:a? ${LEN:+-t $LEN} $enc "$4"
	;;
pair)
	cap=$(label "$3" 54 "(w-text_w)/2" "h-120" white)
	"$ff" -y -loglevel error -ss 0.1 -i "$1" -ss 0.1 -i "$2" -filter_complex "
		[0:v]scale=1422:800,fps=60,crop=956:800:${CROPX:-233}:0[a];[1:v]scale=1422:800,fps=60,crop=956:800:${CROPX:-233}:0[b];
		[a][b]hstack=inputs=2:shortest=1,pad=1920:1080:4:110:color=0x0e0b1a[v0];
		[v0]$(label BEFORE 46 "480-text_w/2" 40 0xc3c8d8),$(label AFTER 46 "1440-text_w/2" 40 0x7ff4ff),$cap[v]" -map "[v]" -map 1:a? ${LEN:+-t $LEN} $enc "$4"
	;;
solo)
	cap=$(caption "$2")
	"$ff" -y -loglevel error -ss 0.1 -i "$1" -filter_complex "[0:v]scale=1920:1080,fps=60,$cap[v]" -map "[v]" -map 0:a? ${SS:+-ss $SS} ${LEN:+-t $LEN} $enc "$3"
	;;
card)
	"$ff" -y -loglevel error -f lavfi -i "color=c=0x0e0b1a:s=1920x1080:r=60:d=$3" -f lavfi -i "anullsrc=r=48000:cl=stereo" -filter_complex "
		[0:v]drawtext=fontfile=title.ttf:text='$(esc "$1")':fontsize=96:fontcolor=0xf3f0e6:x=(w-text_w)/2:y=430,drawtext=fontfile=text.ttf:text='$(esc "$2")':fontsize=46:fontcolor=0xcfa552:x=(w-text_w)/2:y=570,fade=in:0:20,fade=out:st=$(awk "BEGIN{print $3-0.35}"):d=0.35[v]" -map "[v]" -map 1:a -shortest $enc "$4"
	;;
join)
	out=$1
	shift
	: > list.txt
	for part in "$@"; do
		"$ff" -y -loglevel error -i "$part" -f lavfi -i "anullsrc=r=48000:cl=stereo" -filter_complex "[0:v]scale=1920:1080,fps=60[v]" -map "[v]" -map 0:a? -map 1:a -shortest $enc "tmp_$(basename "$part")" 2>/dev/null
		echo "file 'tmp_$(basename "$part")'" >> list.txt
	done
	"$ff" -y -loglevel error -f concat -safe 0 -i list.txt -c copy -movflags +faststart "$out"
	rm -f tmp_*.mp4 list.txt
	;;
esac
