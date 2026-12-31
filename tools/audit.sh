source "$(dirname "$0")/env.sh"
export BOSS=${BOSS:-talos}
list="$ROOT/tools/audit_known.json"
[ "$BOSS" = talos ] || list="$ROOT/tools/audit_known_$BOSS.json"
stage
out=$(cygpath -m "$WORK/audit_$BOSS")
node "$ROOT/tools/audit.mjs" "$GODOT" "$(cygpath -m "$STAGE")" "$out" "$(cygpath -m "$list")" "$@"
bad=$?
cp "$ROOT/tools/pages.mjs" "$WORK/tool/"
(cd "$WORK/tool" && node pages.mjs "$out") || bad=1
ls "$out"/page_*.png 2>/dev/null
exit $bad
