source "$(dirname "$0")/env.sh"
cd "$ROOT/game"
timeout 90 "$GODOT" --headless --path . -s tests/test_fight.gd > "$WORK/logs/rules" 2>&1 &
timeout 90 "$GODOT" --headless --path . -s tests/test_fight.gd -- bots > "$WORK/logs/bots" 2>&1 &
timeout 90 "$GODOT" --headless --path . -s tests/test_input.gd > "$WORK/logs/input" 2>&1 &
wait
bad=0
for suite in rules bots input; do
	echo "== $suite"
	grep "FAIL\|ALL PASSED\|SCRIPT ERROR\|bot skill" "$WORK/logs/$suite" | sort | uniq -c
	grep -q "ALL PASSED" "$WORK/logs/$suite" && ! grep -q "SCRIPT ERROR" "$WORK/logs/$suite" || bad=1
done
exit $bad
