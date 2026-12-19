#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

run -t 5 -- sh -c 'echo o1; sleep 0.1; echo e1 >&2; sleep 0.1; echo o2; sleep 0.1; echo e2 >&2'
check_out_str "na przemian stdout i stderr (kolejnosc wedlug czasu)" "out: o1
err: e1
out: o2
err: e2
koniec: kod 0"
check_code "kod 0" 0

run -t 5 -- sh -c 'printf ab; sleep 0.2; printf "c\nd"; exec 1>&-; sleep 0.1; printf "x\ny" >&2'
check_out_str "linie skladane z kawalkow, resztki bez \\n przy EOF" "out: abc
out: d
err: x
err: y
koniec: kod 0"

run -t 5 -- sh -c 'seq 1 30000 >&2; seq 1 5'
grep '^err: ' "$OUT" | sed 's/^err: //' > e; grep '^out: ' "$OUT" | sed 's/^out: //' > o
seq 1 30000 > exp_e; seq 1 5 > exp_o
if [ "$TIMED_OUT" -eq 0 ] && cmp -s e exp_e && cmp -s o exp_o && [ "$(tail -n 1 "$OUT")" = "koniec: kod 0" ]; then
  pass "170 KB na stderr, potem stdout (bez zakleszczenia, linie nie pomieszane)"
else
  fail "170 KB na stderr, potem stdout (bez zakleszczenia, linie nie pomieszane)" \
    "$( [ "$TIMED_OUT" -eq 1 ] && echo 'przekroczono limit czasu: czytasz najpierw stdout do konca?')" \
    "linii err: $(wc -l < e) (oczekiwano 30000), out: $(wc -l < o) (oczekiwano 5)"
fi

bg_start sh -c 'echo teraz; echo blad >&2; sleep 1; echo potem'
expect_now "linie wypisywane od razu" "out: teraz
err: blad"
bg_wait 3; bg_close
check_out_str "reszta po sekundzie" "out: teraz
err: blad
out: potem
koniec: kod 0"

run -t 5 -- sh -c 'echo ostatnie >&2; exit 5'
check_out_str "kod wyjscia" "err: ostatnie
koniec: kod 5"
run -t 5 -- sh -c 'kill -SEGV $$'
check_out_str "sygnal" "koniec: sygnal 11"
run -t 5 -- ./nie-ma-takiego
check_out_str "nieistniejacy program" "koniec: kod 127"
check_no_leftovers "nie zostaje zaden proces"

summary
