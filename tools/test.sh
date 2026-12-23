source "$(dirname "$0")/env.sh"
cd "$ROOT/game"
suite() {
	log=$1
	shift
	suites="$suites $log"
	timeout 240 "$GODOT" --headless --path . -s "$@" > "$WORK/logs/$log" 2>&1 &
}
suite bots tests/test_fight.gd -- bots
suite referee tests/test_referee.gd
suite hero tests/test_hero.gd
suite hydra_referee tests/test_referee_hydra.gd
suite hydra_bots tests/test_hydra.gd -- bots
for part in 0 1 2 3 4 5; do
	suite "hydra$part" tests/test_hydra.gd -- $part 6
done
for part in 0 1 2 3; do
	suite "rules$part" tests/test_fight.gd -- $part 4
done
wait
suite input tests/test_input.gd
wait
bad=0
for suite in $suites; do
	echo "== $suite"
	grep "FAIL\|ALL PASSED\|SCRIPT ERROR\|bot skill" "$WORK/logs/$suite" | sort | uniq -c
	grep -q "ALL PASSED" "$WORK/logs/$suite" && ! grep -q "SCRIPT ERROR" "$WORK/logs/$suite" || bad=1
done
exit $bad
