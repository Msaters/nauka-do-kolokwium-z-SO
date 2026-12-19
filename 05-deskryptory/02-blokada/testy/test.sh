#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

printf '0\n' > licznik.txt
run -t 10 -- licznik.txt 1 50
check_out_str "1 proces, 50 zwiekszen" "50"

printf '0\n' > licznik.txt
run -t 10 -- licznik.txt 4 100
check_out_str "4 procesy po 100 zwiekszen" "400"
printf '400\n' > exp
check_file "plik licznika po zakonczeniu" exp licznik.txt
if [ ! -e licznik.txt.lock ]; then pass "plik blokady usuniety na koncu"; else fail "plik blokady usuniety na koncu" "licznik.txt.lock nadal istnieje"; fi

printf '1000\n' > licznik.txt
run -t 20 -- licznik.txt 8 200
check_out_str "8 procesow po 200 zwiekszen, start od 1000 (wyscig = zgubione zwiekszenia)" "2600"

for i in 1 2 3; do
  printf '0\n' > l$i.txt
  run -t 20 -- l$i.txt 8 100
  check_out_str "powtorzenie $i: 8 x 100" "800"
done

rm -f brak.txt
run -t 10 -- brak.txt 2 10
check_out_str "plik licznika nie istnieje: start od 0" "20"

summary
