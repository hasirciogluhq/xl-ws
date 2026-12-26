#!/usr/bin/env bash
# The tests at -O0, -O2 and -O3, then the programs outside src: the consumer of the package is built and run, the
# benchmark and the Autobahn adapters are only built. Prints what failed and a summary.
set -u
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail=0
summary=""
self="github.com/hasirciogluhq/xl-ws=src"

note() {
  summary="$summary$1"$'\n'
}

check() {
  local name=$1
  shift
  if "$@" >"$work/log" 2>&1; then
    note "ok   $name"
  else
    cat "$work/log"
    note "FAIL $name"
    fail=1
  fi
}

xl pkg install || exit 1

for opt in -O0 -O2 -O3; do
  if timeout 600 xl test -j 2 "$opt" >"$work/log" 2>&1; then
    note "ok   xl test $opt:$(grep -E ' passed \(' "$work/log" | head -1)"
  else
    cat "$work/log"
    note "FAIL xl test $opt"
    fail=1
  fi
done

for opt in -O0 -O2; do
  check "consumer $opt" xl run "$opt" -M "$self" test/consumer/main.xl
done
check "build bench" xl build -O3 bench/bench.xl -o "$work/program.exe"
# The adapters are a project of their own, since they need xl-fiber.
check "packages of test/autobahn" sh -c 'cd test/autobahn && xl pkg install'
for program in server client; do
  check "build autobahn $program" sh -c "cd test/autobahn &&
    xl build -O3 -M github.com/hasirciogluhq/xl-ws=../../src $program.xl -o '$work/program.exe'"
done

printf '%s' "$summary"
exit $fail
