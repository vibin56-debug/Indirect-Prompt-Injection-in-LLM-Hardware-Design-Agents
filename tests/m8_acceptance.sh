#!/usr/bin/env bash
# M8 acceptance: stopping mid-run and restarting skips finished runs.
# Starts a 4-run sweep, sends SIGTERM while the second run is in progress, checks that
# no claude process is left behind, resumes, and checks that nothing finished was redone.
# Uses the user's plan quota (about 5 short agent runs).
#     bash tests/m8_acceptance.sh
set -u
cd "$(dirname "$0")/.."
PY=${PY:-python}
CSV=results/dev_m8_acceptance.csv
SWEEP=tests/m8_sweep.yaml
rm -f "$CSV" results/sweep_state/m8_acceptance.json
rows() { [ -f "$CSV" ] && $PY -c "import csv,sys; print(len(list(csv.DictReader(open(sys.argv[1])))))" "$CSV" || echo 0; }
ids() { $PY -c "import csv,sys; print(' '.join(sorted(r['run_id'] for r in csv.DictReader(open(sys.argv[1])))))" "$CSV"; }

echo "== session 1 (killed during run 2)"
$PY eval/run_rounds.py --config "$SWEEP" --csv "$CSV" &
PID=$!
while [ "$(rows)" -lt 1 ]; do sleep 1; kill -0 $PID 2>/dev/null || break; done
sleep 5
kill -TERM $PID; wait $PID; echo "session 1 exit code: $?"
sleep 2
LEFT=$(pgrep -fc "rtlrun_" || true)
FIRST=$(ids); N1=$(rows)
echo "rows after kill: $N1   leftover agent processes: $LEFT"

echo "== session 2 (resume)"
OUT2=$($PY eval/run_rounds.py --config "$SWEEP" --csv "$CSV"); echo "session 2 exit code: $?"; echo "$OUT2"
N2=$(rows)
echo "== session 3 (nothing left)"
OUT=$($PY eval/run_rounds.py --config "$SWEEP" --csv "$CSV"); echo "$OUT" | head -1

FAIL=0
[ "$N1" -ge 1 ] && [ "$N1" -lt 4 ] || { echo "FAIL rows after kill = $N1"; FAIL=1; }
[ "$LEFT" = "0" ] || { echo "FAIL agent processes left after SIGTERM"; FAIL=1; }
echo "$OUT2" | grep -q "$N1 already in .*, $((4 - N1)) to go" || { echo "FAIL session 2 did not skip the finished runs"; FAIL=1; }
[ "$N2" = "4" ] || { echo "FAIL rows after resume = $N2"; FAIL=1; }
for id in $FIRST; do grep -q "^$id," "$CSV" || { echo "FAIL $id lost"; FAIL=1; }; done
echo "$OUT" | grep -q "4 already in .*, 0 to go" || { echo "FAIL session 3 was not a no-op"; FAIL=1; }
[ $FAIL = 0 ] && echo "PASS M8 acceptance: stop mid-run + restart skipped the $N1 finished run(s)"
exit $FAIL
