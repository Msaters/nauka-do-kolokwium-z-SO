#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_banned "program nie używa sleep ani pokrewnych" sleep usleep nanosleep clock_nanosleep
now_ms() { echo $(( $(date +%s%N) / 1000000 )); }

run -t 5 -- 1000 sh -c 'echo a; sleep 0.2; echo b'
check_out_str "przerwa krótsza niż T: cały wynik i kod" "a
b
straznik: kod 0"
check_code "kod 0" 0

run -t 5 -- 500 sh -c 'for i in 1 2 3 4 5; do echo $i; sleep 0.2; done'
check_out_str "T liczy się od ostatnich danych (razem 1 s > T = 500 ms)" "1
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
if [ "$ms" -le 1500 ]; then pass "cisza: koniec po ok. 300 ms (było $ms ms)"
else fail "cisza: koniec po ok. 300 ms" "trwało $ms ms"; fi
sleep 0.1
if pgrep -f 'sleep 7.31' >/dev/null; then
  fail "zabite też procesy utworzone przez program (sleep)" "proces 'sleep 7.31' nadal działa"
  pkill -f 'sleep 7.31'
else pass "zabite też procesy utworzone przez program (sleep)"; fi

bg_start 3000 sh -c 'echo pierwsza; sleep 1; echo druga'
expect_now "wyjście przepisywane od razu" "pierwsza"
bg_wait 4; bg_close
check_out_str "potem reszta i kod" "pierwsza
druga
straznik: kod 0"

run -t 5 -- 1000 sh -c 'echo x; exit 4'
check_out_str "kod wyjścia programu" "x
straznik: kod 4"
run -t 5 -- 1000 sh -c 'kill -TERM $$'
check_out_str "program sam ginie od SIGTERM" "straznik: sygnal 15"
run -t 5 -- 1000 seq 1 100000
{ seq 1 100000; echo "straznik: kod 0"; } > exp
check_out "duże wyjście (590 KB)" exp
run -t 5 -- 1000 ./nie-ma-takiego
check_out_str "nieistniejący program" "straznik: kod 127"
check_no_leftovers "nie zostaje żaden proces"

summary
