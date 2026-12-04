#!/usr/bin/env bash
# Shared steps for the UI falsification scripts (DG-74, DG-105). Sourced, not run.
#
# A script sets FILE (repo relative), OLD and NEW (exact text), SUITE and TEST, then calls falsify_main "$@".
# The mutation is an exact string replacement, restored by the reverse replacement. It never checks out or
# overwrites the whole file, so another worker's uncommitted edits in the same file survive.
#
# Modes (argument):
#   (none)        apply, run the one UI test, restore, say whether the test FAILED as expected
#   --dry         apply, show the diff, restore, check the file is back to how it was. No build, no UI test.
#   --build-check apply, build-for-testing to prove the mutation compiles, restore. No UI test.
#
# Run it bare from a normal terminal: scripts/dev/ui-falsify/<name>.sh. It calls scripts/dev/ui-test.sh,
# which Claude Code's sandbox cannot run, so Claude does not run the default mode.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
MODE="${1:-run}"
APPLIED=0

mutate() {  # mutate <from> <to>: replaces <from> exactly once, else exits non-zero
  python3 - "$ROOT/$FILE" "$1" "$2" <<'PY'
import sys
path, old, new = sys.argv[1:4]
text = open(path, encoding="utf-8").read()
n = text.count(old)
if n != 1:
    sys.stderr.write(f"falsify: expected exactly one match in {path}, found {n}:\n  {old}\n")
    sys.exit(2)
open(path, "w", encoding="utf-8").write(text.replace(old, new))
PY
}

state() {  # prints applied, clean or unknown
  python3 - "$ROOT/$FILE" "$OLD" "$NEW" <<'PY'
import sys
path, old, new = sys.argv[1:4]
text = open(path, encoding="utf-8").read()
print("applied" if text.count(new) == 1 and old not in text else "clean" if text.count(old) == 1 and new not in text else "unknown")
PY
}

restore() {
  [ "$APPLIED" = 1 ] || return 0
  APPLIED=0
  mutate "$NEW" "$OLD" || echo "falsify: COULD NOT RESTORE $FILE. Undo by hand: replace '$NEW' with '$OLD'" >&2
}

falsify_main() {
  cd "$ROOT" || exit 1
  # A run that was killed before it restored leaves the mutation in place: undo it first (idempotent).
  case "$(state)" in
    applied) echo "falsify: $FILE still carries an earlier mutation, restoring it first"; APPLIED=1; restore ;;
    unknown) echo "falsify: $FILE matches neither the original nor the mutated text; the source changed. Update OLD in $0" >&2; exit 2 ;;
  esac
  local before after
  before="$(git diff -- "$FILE" | shasum)"
  trap restore EXIT INT TERM HUP
  mutate "$OLD" "$NEW" || exit 2
  APPLIED=1
  echo "falsify: mutated $FILE"
  git diff --stat -- "$FILE"
  rc=0
  case "$MODE" in
    --dry)
      git diff -U0 -- "$FILE" | grep '^[-+][^-+]' ;;
    --build-check)
      xcodebuild -quiet -project "$ROOT/DanceGuru.xcodeproj" -scheme DanceGuru \
        -destination 'generic/platform=iOS Simulator' -derivedDataPath "$ROOT/DerivedData/ui-tests" build-for-testing \
        >"${TMPDIR:-/tmp}/falsify-build.log" 2>&1
      rc=$?
      [ "$rc" = 0 ] && echo "falsify: the mutation compiles" || { echo "falsify: BUILD FAILED, see ${TMPDIR:-/tmp}/falsify-build.log"; grep -m5 'error:' "${TMPDIR:-/tmp}/falsify-build.log"; } ;;
    *)
      local log="${TMPDIR:-/tmp}/falsify-$TEST.log"
      "$ROOT/scripts/dev/ui-test.sh" "-only-testing:DanceGuruUITests/$SUITE/$TEST" >"$log" 2>&1
      rc=$?
      echo "falsify: ui-test.sh exited $rc, log $log" ;;
  esac
  restore
  trap - EXIT INT TERM HUP
  after="$(git diff -- "$FILE" | shasum)"
  if [ "$(state)" = clean ] && [ "$before" = "$after" ]; then echo "falsify: $FILE restored, same diff as before"; else echo "falsify: WARNING $FILE is not back to how it was" >&2; exit 3; fi
  [ "$MODE" = --dry ] && { echo "falsify: dry run done"; exit 0; }
  [ "$MODE" = --build-check ] && exit "$rc"
  if grep -q "Test Case '-\[DanceGuruUITests.$SUITE $TEST\]' failed" "$log"; then
    echo "RESULT: $SUITE/$TEST FAILED with the behaviour broken, as expected"; exit 0
  elif grep -q "Test Case '-\[DanceGuruUITests.$SUITE $TEST\]' passed" "$log"; then
    echo "RESULT: $SUITE/$TEST PASSED with the behaviour broken: the test does NOT cover it"; exit 1
  else
    echo "RESULT: inconclusive, the test did not run to a verdict (build or launch error). Read $log"; exit 2
  fi
}
