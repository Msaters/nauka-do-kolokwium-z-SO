#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

run -i "$(tfile wejscie1.txt)" --
check_out "proste liczby (takze ujemne i ze spacjami z przodu)" "$(tfile wyjscie1.txt)"
check_code "kod wyjscia 0" 0

printf '1\nabc\n2\n\n12abc\n3\n99999999999999999999999\n4\n' > in2
run -i in2 --
check_out_str "niepoprawne linie sa pomijane" "1
3
6
10"

printf '5\n6' > in3
run -i in3 --
check_out_str "ostatnia linia bez znaku nowej linii" "5
11"

: > in4
run -i in4 --
check_out_str "puste wejscie" ""
check_code "puste wejscie: kod 0" 0

seq 1 20000 > in5
seq 1 20000 | awk '{s+=$1; print s}' > exp5
run -i in5 --
check_out "20000 linii (linie przecinaja granice bufora read)" exp5

bg_start
feed '4'
sleep 0.2
feed '2\n'
expect_now "liczba przyslana w dwoch kawalkach (4, potem 2\\n)" "42"
feed '-40\n'
expect_now "suma wypisana od razu, przed EOF" "42
2"
feed '1'
sleep 0.2
expect_now "niedokonczona linia jeszcze nie jest liczona" "42
2"
bg_close
bg_wait 3
check_out_str "po EOF dokonczona ostatnia linia" "42
2
3"
check_code "po EOF program konczy sie z kodem 0" 0

summary
