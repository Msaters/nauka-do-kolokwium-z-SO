#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

expected() { awk -v n="$1" 'BEGIN { for (k = 1; k <= n; k++) printf "%s: %d\n", (k % 2 ? "B" : "A"), k; print "koniec" }'; }

if command -v nm > /dev/null && ! nm -D "$PROG" 2>/dev/null | grep -qE ' U socketpair(@|$)'; then
  fail "program tworzy gniazdo przez socketpair" "w programie nie ma wywołania socketpair"
else pass "program tworzy gniazdo przez socketpair"; fi

expected 1 > exp; run -t 5 -- 1
check_out "N=1" exp
check_code "kod 0" 0
expected 4 > exp; run -t 5 -- 4
check_out "N=4 (jak w przykładzie)" exp
expected 1000 > exp; run -t 10 -- 1000
check_out "N=1000, stdout do pliku" exp
expected 7 > exp; run_pipe -t 5 -- 7
check_out "N=7, stdout do rury" exp
expected 100000 > exp; run -t 20 -- 100000
check_out "N=100000" exp
check_code "kod 0" 0
check_no_leftovers "nie zostaje żaden proces"

summary
