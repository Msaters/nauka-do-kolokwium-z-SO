#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

expected() { # expected <N> <plik>
  awk -v n="$1" '{ s[(NR - 1) % n] += $1 } END { for (i = 0; i < n; i++) { printf "dziecko %d: %d\n", i, s[i]; t += s[i] } printf "suma: %d\n", t }' "$2"
}
check_case() { # check_case <opis> <N> <plik>
  run -t 10 -- "$2" "$3"
  expected "$2" "$3" > exp
  check_out "$1" exp
}

seq 1 10 > dziesiec.txt
check_case "N=1, liczby 1..10" 1 dziesiec.txt
check_code "kod 0" 0
check_case "N=3, liczby 1..10" 3 dziesiec.txt
check_case "N=10, każde dziecko jedna liczba" 10 dziesiec.txt
check_case "N=16 > liczby linii (część dzieci ma sumę 0)" 16 dziesiec.txt
printf -- '-5\n100\n-7\n3000000000\n0\n42\n' > mieszane.txt
check_case "liczby ujemne i większe niż int, N=4" 4 mieszane.txt
: > pusty.txt
check_case "pusty plik, N=5" 5 pusty.txt
seq 1 300000 > duzy.txt
check_case "300000 linii, N=7" 7 duzy.txt
check_no_leftovers "wszystkie dzieci pogrzebane"
check_forks_before_wait -r "N=5: wszystkie dzieci powstają, zanim rodzic zacznie odbierać wyniki" 5 5 dziesiec.txt
run -t 5 -- 3 nie_ma_takiego.txt
check_code_nonzero "nieistniejący plik: błąd"

summary
