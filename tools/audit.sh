source "$(dirname "$0")/env.sh"
out=$(cygpath -m "$WORK/audit")
node "$ROOT/tools/audit.mjs" "$GODOT" "$ROOT/game" "$out" "$(cygpath -m "$ROOT/tools/audit_known.json")" "$@"
bad=$?
cp "$ROOT/tools/pages.mjs" "$WORK/tool/"
(cd "$WORK/tool" && node pages.mjs "$out") || bad=1
ls "$out"/page_*.png 2>/dev/null
exit $bad
