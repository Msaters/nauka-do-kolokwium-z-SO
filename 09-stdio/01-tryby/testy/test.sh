#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

bg_start brak
sleep 0.2
feed 'ab'
expect_now_raw "brak: znaki widać od razu, bez końca linii" 'AB'
feed 'c\n'
expect_now_raw "brak: reszta linii" 'ABC\n'
bg_close; bg_wait 3
check_out_str "brak: koniec bez powtórzeń" "ABC
dziecko: 4
rodzic: koniec"
check_code "kod 0" 0

bg_start linie
sleep 0.2
feed 'ab'
still_raw "linie: niedokończona linia jeszcze niewidoczna" ''
feed 'c\n'
expect_now_raw "linie: całą linię widać od razu po \\n" 'ABC\n'
feed 'de'
still_raw "linie: kolejny kawałek bez \\n czeka" 'ABC\n'
bg_close; bg_wait 3
check_out_str "linie: ostatnia linia bez \\n wypisana raz (fflush przed fork)" "ABC
DEdziecko: 6
rodzic: koniec"

bg_start pelne
sleep 0.2
feed 'abc\nxyz\n'
still_raw "pełne: nic nie widać przed zapełnieniem bufora" ''
bg_close; bg_wait 3
check_out_str "pełne: na końcu wszystko, bez powtórzeń" "ABC
XYZ
dziecko: 8
rodzic: koniec"

bg_start pelne
sleep 0.2
feed "$(head -c 5000 /dev/zero | tr '\0' 'a')"
sleep 0.4
sz=$(stat -c %s "$OUT")
if [ "$sz" -eq 4096 ]; then pass "pełne: po 5000 znakach na wyjściu dokładnie 4096 bajtów"
else fail "pełne: po 5000 znakach na wyjściu dokładnie 4096 bajtów" "jest $sz bajtów"; fi
bg_close; bg_wait 3
{ head -c 5000 /dev/zero | tr '\0' 'A'; printf 'dziecko: 5000\nrodzic: koniec\n'; } > exp
check_out "pełne: 5000 znaków, potem dziecko i rodzic" exp

run_pipe -- linie < /dev/null
check_out_str "stdout do rury, puste wejście" "dziecko: 0
rodzic: koniec"
check_no_leftovers "nie zostaje żaden proces"

summary
