source "$(dirname "$0")/env.sh"
cd "$ROOT/game"
suite() {
	log=$1
	shift
	suites="$suites $log"
	while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-12}" ]; do wait -n; done
	timeout 1800 "$GODOT" --headless --path . -s "$@" > "$WORK/logs/$log" 2>&1 &
}
suite bots tests/test_fight.gd -- bots
suite referee tests/test_referee.gd
suite hero tests/test_hero.gd
suite hydra_referee tests/test_referee_hydra.gd
suite hydra_bots tests/test_hydra.gd -- bots
for part in 0 1 2 3 4 5 6 7 8 9 10 11; do
	suite "hydra$part" tests/test_hydra.gd -- $part 12
done
for part in 0 1 2 3; do
	suite "rules$part" tests/test_fight.gd -- $part 4
done
for boss in minotaur medusa; do
	[ -f tests/test_$boss.gd ] || continue
	suite ${boss}_referee tests/test_referee_$boss.gd
	suite ${boss}_bots tests/test_$boss.gd -- bots
	for part in 0 1 2 3; do
		suite "$boss$part" tests/test_$boss.gd -- $part 4
	done
done
for part in talos hydra minotaur medusa hero; do
	suite "lab_$part" tests/test_lab.gd -- $part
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
