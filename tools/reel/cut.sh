# usage: cut.sh [out.mp4]   builds each segment of cut.txt into parts/ and joins them
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../.." && pwd)"
out=${1:-$root/.work/film/aesthetics_showcase.mp4}
work="$root/.work/reel"
mkdir -p "$work/parts"
n=0
list=""
while IFS='|' read -r kind clip caption opts; do
	[ -z "$kind" ] && continue
	n=$((n + 1))
	part="$work/parts/$(printf '%02d' $n)_$(echo "$clip" | tr ' :,' '___').mp4"
	list="$list $part"
	[ -f "$part" ] && [ -z "$FORCE" ] && continue
	case $kind in
	card) bash "$here/compose.sh" card "$clip" "$caption" "${opts:-2.5}" "$part" < /dev/null ;;
	wipe) env $opts bash "$here/compose.sh" wipe "$work/before/$clip.mp4" "$work/after/$clip.mp4" "$caption" "$part" < /dev/null ;;
	pair) env $opts bash "$here/compose.sh" pair "$work/before/$clip.mp4" "$work/after/$clip.mp4" "$caption" "$part" < /dev/null ;;
	solo) env $opts bash "$here/compose.sh" solo "$work/after/$clip.mp4" "$caption" "$part" < /dev/null ;;
	esac
	[ -f "$part" ] || echo "FAILED: $kind $clip"
done < <(tr -d '\r' < "$here/cut.txt")
bash "$here/compose.sh" join "$out" $list < /dev/null
echo "$out"
