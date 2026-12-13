#!/bin/sh
# Run from the repository root. The optional argument selects an existing teletype program.
set -eu
bin=${1:-build/LM69-TTY}
work=$(mktemp -d "${TMPDIR:-/tmp}/lm69.XXXXXXXX")
trap 'rm -f "$work/out" "$work/bad" "$work/err"; rmdir "$work"' EXIT
for flight in perfect good success failure damage oxygen reversal rounding; do
    "$bin" --echo < "test/${flight}_input.txt" > "$work/out"
    diff -u "test/${flight}_output_expected.txt" "$work/out"
    printf 'PASS  %s\n' "$flight"
done
printf '7\n201\nNaN\n-1\nxxx\n' > "$work/bad"
cat test/perfect_input.txt >> "$work/bad"
"$bin" < "$work/bad" > "$work/out"
test "$(grep -o 'NOT POSSIBLE' "$work/out" | wc -l)" -eq 5
grep -q 'PERFECT LANDING' "$work/out"
if "$bin" < /dev/null > "$work/out" 2> "$work/err"; then
    exit 1
fi
grep -q 'END OF INPUT' "$work/err"
printf 'PASS  input validation and end of file\n'
