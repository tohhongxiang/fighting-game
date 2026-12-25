# usage: batch.sh <before|after> <lane file>   each line: beat [ENV=VALUE ...] [as=<name>]
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tree=$1
out="$here/../../.work/reel"
mkdir -p "$out/$tree"
while read -r beat rest; do
	[ -z "$beat" ] && continue
	name=$beat
	envs=""
	for word in $rest; do
		case $word in as=*) name=${word#as=} ;; *) envs="$envs $word" ;; esac
	done
	[ -f "$out/$tree/$name.mp4" ] && [ -z "$FORCE" ] && continue
	[ "$name" != "$beat" ] && [ -f "$out/$tree/$beat.mp4" ] && mv "$out/$tree/$beat.mp4" "$out/$tree/$beat.keep"
	env $envs bash "$here/reel.sh" "$tree" "$beat" > "$out/$tree/$name.log" 2>&1 < /dev/null
	[ "$name" != "$beat" ] && mv "$out/$tree/$beat.mp4" "$out/$tree/$name.mp4"
	[ -f "$out/$tree/$beat.keep" ] && mv "$out/$tree/$beat.keep" "$out/$tree/$beat.mp4"
	echo "$(date +%H:%M:%S) $tree $name $(grep -c "ERROR" "$out/$tree/$name.log") errors"
done < <(tr -d "\r" < "$2")
