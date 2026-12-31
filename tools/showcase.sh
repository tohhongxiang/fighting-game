source "$(dirname "$0")/env.sh"
[ -d "$WORK/tool/node_modules/ffmpeg-static" ] || (cd "$WORK/tool" && bun add ffmpeg-static >/dev/null 2>&1)
movie=$(cygpath -m "$WORK/film/${NAME:-showcase}")
stage
cd "$STAGE"
"$GODOT" $SIDE --path . --resolution 1600x900 --fixed-fps 60 --write-movie "$movie.avi" -s tests/${SCRIPT:-showcase}.gd 2>&1 | grep -A5 "SCRIPT ERROR\|SHADER ERROR"
"$WORK/tool/node_modules/ffmpeg-static/ffmpeg.exe" -y -loglevel error -i "$movie.avi" -vf scale=1280:-2 -c:v libx264 -crf 25 -preset slow -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart "$movie.mp4"
rm "$movie.avi"
echo "$movie.mp4"
