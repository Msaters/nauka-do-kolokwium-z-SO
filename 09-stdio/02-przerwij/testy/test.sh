#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

printf 'ala\nma\nkota' > in1
run -t 3 -i in1 -- wynik.txt
check_out_str "EOF: koniec, linii: 3" "koniec, linii: 3"
check_code "kod 0" 0
printf '1: ala\n2: ma\n3: kota' > exp1
check_file "plik z numerami linii (ostatnia bez \\n)" exp1 wynik.txt

bg_start wynik.txt
sleep 0.2
feed 'pierwsza\ndruga\ntrzecia\n'
sleep 0.4
sz=$(stat -c %s wynik.txt 2>/dev/null || echo brak)
if [ "$sz" = "0" ]; then pass "przed końcem plik jest pusty (pełne buforowanie, bufor 1 MiB)"
else fail "przed końcem plik jest pusty (pełne buforowanie, bufor 1 MiB)" "rozmiar pliku: $sz"; fi
kill -INT "$BG_PID" 2>/dev/null
for i in $(seq 20); do kill -0 "$BG_PID" 2>/dev/null || break; sleep 0.05; done
if kill -0 "$BG_PID" 2>/dev/null; then
  fail "SIGINT w czasie czekania na dane: koniec od razu" "po 1 s program nadal działa"
else
  pass "SIGINT w czasie czekania na dane: koniec od razu"
fi
bg_wait 2; bg_close
check_out_str "SIGINT: przerwano, linii: 3" "przerwano, linii: 3"
check_code "kod 130" 130
printf '1: pierwsza\n2: druga\n3: trzecia\n' > exp2
check_file "po SIGINT w pliku jest wszystko, co przeczytano" exp2 wynik.txt

seq 1 120000 > duzo
sed = duzo | paste -d' ' - - | sed 's/ /: /' > exp_duzo
bg_start wynik2.txt
sleep 0.2
feed "$(cat duzo)\n"
sleep 0.5
kill -INT "$BG_PID" 2>/dev/null
bg_wait 3; bg_close
check_out_str "120000 linii (ok. 800 KB), potem SIGINT" "przerwano, linii: 120000"
check_file "duży plik kompletny po SIGINT (bufor opróżniony)" exp_duzo wynik2.txt
check_no_leftovers "nie zostaje żaden proces"

summary
