#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

printf 'Ala ma kota\nKot ma Ale 123!\n' > in1
run -t 3 -i in1 --
check_out_str "dwie linie + podsumowanie dziecka po EOF" "ALA MA KOTA
KOT MA ALE 123!
dziecko: przetworzono 28 bajtow"
check_code "kod 0" 0

: > in2
run -t 3 -i in2 --
check_out_str "puste wejscie" "dziecko: przetworzono 0 bajtow"

head -c 300000 /dev/urandom | base64 > in3
tr 'a-z' 'A-Z' < in3 > exp
echo "dziecko: przetworzono $(wc -c < in3) bajtow" >> exp
run -t 5 -i in3 --
check_out "duze wejscie (ok. 400 KB)" exp

bg_start
feed 'ala\n'
expect_now "odpowiedz od razu po linii" "ALA"
feed 'ma kota\n'
expect_now "druga linia" "ALA
MA KOTA"
bg_close
bg_wait 3
check_out_str "po EOF: podsumowanie (shutdown, nie close!)" "ALA
MA KOTA
dziecko: przetworzono 12 bajtow"
check_no_leftovers "dziecko pogrzebane"

summary
