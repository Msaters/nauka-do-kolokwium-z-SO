#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_banned "program nie używa sleep ani pokrewnych" sleep usleep nanosleep clock_nanosleep

sig() { kill -"$1" "$BG_PID" 2>/dev/null; }

run -t 3 --
check_out_str "puste wejście" "koniec |0|0|"
check_code "kod 0" 0

printf '1\n2\n3\n-10\n' > in1
run -t 3 -i in1 --
check_out_str "cztery liczby z pliku" "koniec |4|-4|"

bg_start
sleep 0.3
sig USR1
expect_now "SIGUSR1 przed danymi" "|0|0|"
feed '5\n3\n'
sleep 0.1
sig USR1
expect_now "SIGUSR1 po dwóch liczbach" "|0|0|
|2|8|"
check_idle "brak aktywnego czekania" "$BG_PID"
feed '10\n'
sleep 0.1
sig USR1
expect_now "SIGUSR1 po kolejnej liczbie" "|0|0|
|2|8|
|3|18|"
sig USR2
expect_now "SIGUSR2: zerowanie" "|0|0|
|2|8|
|3|18|
zerowanie"
feed '7\n'
sleep 0.1
sig USR1
expect_now "po zerowaniu liczymy od nowa" "|0|0|
|2|8|
|3|18|
zerowanie
|1|7|"
for i in $(seq 1 20); do sig USR2; sleep 0.02; done
sleep 0.2
if kill -0 "$BG_PID" 2>/dev/null; then pass "20 sygnałów w trakcie czekania: program działa dalej"
else fail "20 sygnałów w trakcie czekania: program działa dalej" "program się zakończył"; fi
feed '100\n'
bg_close
bg_wait 3
if [ "$(tail -n 1 "$OUT")" = "koniec |1|100|" ]; then pass "EOF: koniec z licznikami po ostatnim zerowaniu"
else fail "EOF: koniec z licznikami po ostatnim zerowaniu" "ostatnia linia: oczekiwano „koniec |1|100|”, jest $(_linia "$OUT" "$")"; fi
check_code "kod 0" 0

bg_start
sleep 0.3
feed '4\n4\n'
sleep 0.1
sig INT
bg_wait 3
check_out_str "SIGINT: przerwano" "przerwano |2|8|"
check_code "kod 1 po SIGINT" 1
check_no_leftovers "nie zostaje żaden proces"

summary
