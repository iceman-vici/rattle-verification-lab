#!/usr/bin/env bash
set -eu
here=$(cd "$(dirname "$0")" && pwd)
blocked(){ echo "BLOCKED $*"; exit 2; }
src="$here/capped/src/lib.rt"
grep -Fqx '    if x < y { x } else { y }' "$src" || blocked "unexpected fixture"
echo "Host $(uname -sm)"
[[ $(uname -sm) == 'Linux x86_64' ]] || blocked "requires x86-64 Linux with AVX2"
grep -qw avx2 /proc/cpuinfo || blocked "AVX2 unavailable"
command -v bazel >/dev/null || blocked "missing bazel"
cd "${1:?Pass the bootstrapped rattle/ directory}"
[[ -x build/rattle && -d tests ]] || blocked "missing Rattle build or tests"
logs=$(mktemp -d "$here/logs.XXXXXXXX")
echo "Logs $logs"
d=$(mktemp -d tests/payout_probe_XXXXXXXX)
trap 'rm -rf -- "$d"' EXIT
cp -R "$here/capped" "$d/"
target="//$d/capped:capped"
build(){
  bazel build "$target" >"$logs/$1.log" 2>&1 || { tail -100 "$logs/$1.log"; return 1; }
}
build baseline || blocked "baseline build failed"
echo "PASS baseline"
sed 's/else { y }/else { x }/' "$src" >"$d/capped/src/lib.rt"
diff -u "$src" "$d/capped/src/lib.rt" >"$logs/mutation.diff" || [[ $? == 1 ]]
[[ -s "$logs/mutation.diff" ]] || blocked "mutation absent"
if build mutant; then echo 'FAIL mutant built successfully'; exit 1; fi
cp "$src" "$d/capped/src/lib.rt"
build recovery || blocked "restored baseline failed"
echo "PASS restored baseline"
echo "REVIEW mutant.log for a failed payout return proof. Infrastructure or syntax errors do not count."
exit 3
