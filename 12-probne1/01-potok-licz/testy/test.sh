#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

# expect_wc <kod/sygnal> <polecenie...> -- oczekiwane wyjscie liczone przez wc
expect_wc() {
  local st="$1"; shift
  local l w b
  read -r l w b < <("$@" 2>/dev/null | wc -l -w -c)
  printf 'linie: %d, slowa: %d, bajty: %d\n%s\n' "$l" "$w" "$b" "$st"
}

run -t 5 -- echo ala ma kota
check_out_str "echo ala ma kota" "linie: 1, slowa: 3, bajty: 12
kod: 0"
check_code "kod 0" 0

run -t 5 -- seq 1 100000
expect_wc "kod: 0" seq 1 100000 > exp
check_out "seq 1 100000 (ok. 590 KB przez rure)" exp

printf 'slowo   rozciete\tna\n\n  wiele   \n odczytow' > tekst.txt
head -c 20000 /dev/zero | tr '\0' 'x' >> tekst.txt
printf ' koniec' >> tekst.txt
run -t 5 -- cat tekst.txt
expect_wc "kod: 0" cat tekst.txt > exp
check_out "biale znaki, tabulatory, slowo dluzsze niz bufor, brak \\n na koncu" exp

run -t 5 -- sh -c 'echo raz; exit 3'
check_out_str "kod wyjscia programu" "linie: 1, slowa: 1, bajty: 4
kod: 3"
run -t 5 -- sh -c 'echo przed; kill -9 $$'
check_out_str "program zabity sygnalem 9" "linie: 1, slowa: 1, bajty: 6
sygnal: 9"
run -t 5 -- true
check_out_str "brak wyjscia" "linie: 0, slowa: 0, bajty: 0
kod: 0"
run -t 5 -- ./nie-ma-takiego-programu
check_out_str "nieistniejacy program: kod 127" "linie: 0, slowa: 0, bajty: 0
kod: 127"
run -t 5 -- sh -c 'echo na stderr >&2; echo na stdout'
check_out_str "stderr programu nie jest liczony" "linie: 1, slowa: 2, bajty: 10
kod: 0"
check_no_leftovers "nie zostaje zaden proces"

summary
