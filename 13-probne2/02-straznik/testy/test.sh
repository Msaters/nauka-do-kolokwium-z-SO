#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"
now_ms() { echo $(( $(date +%s%N) / 1000000 )); }

run -t 5 -- 1000 sh -c 'echo a; sleep 0.2; echo b'
check_out_str "przerwa krotsza niz T: caly wynik i kod" "a
b
straznik: kod 0"
check_code "kod 0" 0

run -t 5 -- 500 sh -c 'for i in 1 2 3 4 5; do echo $i; sleep 0.2; done'
check_out_str "T liczy sie od ostatnich danych (razem 1 s > T = 500 ms)" "1
2
3
4
5
straznik: kod 0"

t0=$(now_ms)
run -t 4 -- 300 sh -c 'echo a; sleep 7.31; echo b'
ms=$(( $(now_ms) - t0 ))
check_out_str "cisza: komunikat i SIGKILL" "a
straznik: cisza przez 300 ms
straznik: sygnal 9"
if [ "$ms" -le 1500 ]; then pass "cisza: koniec po ok. 300 ms (bylo $ms ms)"
else fail "cisza: koniec po ok. 300 ms" "trwalo $ms ms (czekasz na EOF, a wnuk trzyma rure?)"; fi
sleep 0.1
if pgrep -f 'sleep 7.31' >/dev/null; then
  fail "zabita cala grupa (wnuk 'sleep' tez)" "proces 'sleep 7.31' nadal dziala"
  pkill -f 'sleep 7.31'
else pass "zabita cala grupa (wnuk 'sleep' tez)"; fi

bg_start 3000 sh -c 'echo pierwsza; sleep 1; echo druga'
expect_now "wyjscie przepisywane od razu" "pierwsza"
bg_wait 4; bg_close
check_out_str "potem reszta i kod" "pierwsza
druga
straznik: kod 0"

run -t 5 -- 1000 sh -c 'echo x; exit 4'
check_out_str "kod wyjscia programu" "x
straznik: kod 4"
run -t 5 -- 1000 sh -c 'kill -TERM $$'
check_out_str "program sam ginie od SIGTERM" "straznik: sygnal 15"
run -t 5 -- 1000 seq 1 100000
{ seq 1 100000; echo "straznik: kod 0"; } > exp
check_out "duze wyjscie (590 KB)" exp
run -t 5 -- 1000 ./nie-ma-takiego
check_out_str "nieistniejacy program" "straznik: kod 127"
check_no_leftovers "nie zostaje zaden proces"

summary
