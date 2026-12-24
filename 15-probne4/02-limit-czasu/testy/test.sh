#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_banned "program nie używa sleep ani pokrewnych" sleep usleep nanosleep clock_nanosleep

printf '#!/bin/sh\nexit 3\n' > kod3; printf '#!/bin/sh\nkill -TERM $$\n' > zabij_sie
printf '#!/bin/sh\necho "$#: $*"\n' > argumenty; chmod +x kod3 zabij_sie argumenty
ms() { echo $(( $(date +%s%N) / 1000000 )); }
check_sorted() { # check_sorted <nazwa> <plik oczekiwany> -- porownanie po posortowaniu linii
  sort "$OUT" > posort
  if cmp -s <(sort "$2") posort; then pass "$1"
  else mapfile -t d < <(_tabela <(sort "$2") posort "jest (posortowane)"); fail "$1" "posortowane wyniki różnią się:" "${d[@]}"; fi
}

printf 'true\nfalse\n\n./kod3\n./zabij_sie\nnie_ma_takiego_programu\n./argumenty  a b   c d e f g h i j k l m n\n' > in1
printf '[1] exit 0\n[2] exit 1\n[3] exit 3\n[4] signal 15\n[5] exit 127\n14: a b c d e f g h i j k l m n\n[6] exit 0\n' > exp
run -i in1 -t 5 -- 1 2000
check_out "K=1: wyniki po kolei (pusta linia pominięta, 127, sygnał, wiele argumentów)" exp
check_code "kod 0" 0

printf 'sleep 7.3\ntrue\n' > in2
t0=$(ms); run -i in2 -t 5 -- 2 300; dt=$(( $(ms) - t0 ))
printf '[2] exit 0\n[1] limit czasu\n' > exp
check_out "K=2 T=300: sleep 7.3 przerwany, true kończy się wcześniej" exp
if [ "$dt" -ge 250 ] && [ "$dt" -lt 1200 ]; then pass "limit czasu po ok. 300 ms (koniec po $dt ms)"
else fail "limit czasu po ok. 300 ms" "program skończył się po $dt ms, oczekiwano od 250 do 1200 ms"; fi
if pgrep -f '^sleep 7\.3$' > /dev/null; then fail "polecenie po limicie czasu jest zabite" "proces sleep 7.3 nadal działa"; pkill -f '^sleep 7\.3$'
else pass "polecenie po limicie czasu jest zabite"; fi

printf 'sleep 0.4\nsleep 0.4\nsleep 0.4\nsleep 0.4\n' > in3
t0=$(ms); run -i in3 -t 5 -- 3 2000; dt=$(( $(ms) - t0 ))
if [ "$dt" -ge 750 ] && [ "$dt" -lt 1300 ]; then pass "K=3: najwyżej 3 naraz, cztery sleep 0.4 trwają ok. 0.8 s ($dt ms)"
else fail "K=3: najwyżej 3 naraz, cztery sleep 0.4 trwają ok. 0.8 s" "trwało $dt ms, oczekiwano od 750 do 1300 ms"; fi
printf '[1] exit 0\n[2] exit 0\n[3] exit 0\n[4] exit 0\n' > exp
check_sorted "K=3: cztery wyniki (po posortowaniu)" exp

printf 'sleep 0.6\nsleep 0.2\n./zabij_sie\n' > in4
run -i in4 -t 5 -- 3 2000
printf '[3] signal 15\n[2] exit 0\n[1] exit 0\n' > exp
check_out "wyniki w kolejności kończenia się" exp

printf 'sleep 0.5\nsleep 0.1\nsleep 0.1\n' > in5
t0=$(ms); run -i in5 -t 5 -- 2 2000; dt=$(( $(ms) - t0 ))
if [ "$dt" -lt 750 ]; then pass "zwolnione miejsce od razu zajmuje następne polecenie ($dt ms)"
else fail "zwolnione miejsce od razu zajmuje następne polecenie" "trwało $dt ms, oczekiwano poniżej 750 ms"; fi

# wiele polecen z limitem: kazde ma wlasny czas
printf 'sleep 7.4\nsleep 0.2\nsleep 7.4\n' > in6
t0=$(ms); run -i in6 -t 5 -- 2 500; dt=$(( $(ms) - t0 ))
printf '[2] exit 0\n[1] limit czasu\n[3] limit czasu\n' > exp
check_out "każde polecenie ma własny limit liczony od swojego startu" exp
if [ "$dt" -ge 600 ] && [ "$dt" -lt 1400 ]; then pass "trzecie polecenie zabite ok. 500 ms po swoim starcie (koniec po $dt ms)"
else fail "trzecie polecenie zabite ok. 500 ms po swoim starcie" "program skończył się po $dt ms, oczekiwano od 600 do 1400 ms"; fi

bg_start 1 5000
feed 'sleep 2\n'
sleep 0.3
check_idle "brak aktywnego czekania (polecenie działa)" "$BG_PID"
sleep 1
expect_now "wynik od razu po zakończeniu polecenia" "[1] exit 0"
check_idle "brak aktywnego czekania (nic nie przychodzi na stdin)" "$BG_PID"
feed 'true\n'
expect_now "kolejne polecenie później" "[1] exit 0
[2] exit 0"
bg_close
bg_wait 3
check_code "EOF: kod 0" 0

: > pusty; run -i pusty -t 5 -- 4 1000
check_out_str "puste wejście" ""

seq 1 30 | sed 's/.*/true/' > in7
run -i in7 -t 10 -- 4 2000
seq 1 30 | sed 's/.*/[&] exit 0/' > exp
check_sorted "30 poleceń, K=4: każde raz (po posortowaniu)" exp
check_no_leftovers "nie zostaje żaden proces"

summary
