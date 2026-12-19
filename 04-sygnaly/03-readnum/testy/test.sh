#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

bg_start 1
feed '5\n'
expect_now "liczba wczytana od razu" "liczba: 5"
sleep 1.3
expect_now "po 1 s bez danych: timeout" "liczba: 5
timeout"
feed '7\n'
expect_now "po timeoucie mozna dalej wczytywac" "liczba: 5
timeout
liczba: 7"
sleep 1.2
expect_now "drugi timeout tez dziala (siglongjmp przywraca maske sygnalow!)" "liczba: 5
timeout
liczba: 7
timeout"
feed 'abc\n'
sleep 0.2
feed '-2\n'
expect_now "niepoprawna linia pominieta" "liczba: 5
timeout
liczba: 7
timeout
liczba: -2"
bg_close
bg_wait 2
check_out_str "EOF: wypisuje sume" "liczba: 5
timeout
liczba: 7
timeout
liczba: -2
suma: 10"
check_code "kod 0" 0

# licznik czasu liczy sie dla kazdej linii osobno
bg_start 1
for i in 1 2 3 4; do sleep 0.7; feed "$i\n"; done
bg_close
bg_wait 2
check_out_str "4 linie co 0,7 s przy T=1: zadnego timeoutu (alarm wylaczany po wczytaniu)" "liczba: 1
liczba: 2
liczba: 3
liczba: 4
suma: 10"

bg_start 2
feed '3\n'
expect_now "T=2: liczba" "liczba: 3"
sleep 0.2
kill -INT "$BG_PID"
bg_wait 2
check_out_str "SIGINT przerywa czekanie" "liczba: 3
przerwano
suma: 3"
check_code "SIGINT: kod 0 (obsluzony)" 0

run --
check_code_nonzero "brak argumentu: blad"

summary
