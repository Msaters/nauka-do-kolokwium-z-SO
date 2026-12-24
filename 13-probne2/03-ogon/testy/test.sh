#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_tail() { # check_tail <opis> <N> <plik>
  run -t 5 -- "$2" "$3"
  tail -n "$2" "$3" > exp
  check_out "$1" exp
}

seq 1 20 > l20.txt
check_tail "N=3 z 20 linii" 3 l20.txt
check_code "kod 0" 0
check_tail "N=1" 1 l20.txt
check_tail "N=20 (cały plik)" 20 l20.txt
check_tail "N=100 > liczby linii (cały plik)" 100 l20.txt
printf 'raz\ndwa\ntrzy bez konca linii' > bez_nl.txt
check_tail "ostatnia linia bez \\n" 2 bez_nl.txt
check_tail "ostatnia linia bez \\n, N=1" 1 bez_nl.txt
printf '\n\n\n\n' > puste_linie.txt
check_tail "same puste linie" 2 puste_linie.txt
: > pusty.txt
check_tail "pusty plik" 5 pusty.txt
{ head -c 10000 /dev/zero | tr '\0' 'a'; echo; echo krotka; head -c 9000 /dev/zero | tr '\0' 'b'; echo; } > dlugie.txt
check_tail "linie dłuższe niż blok 4096 B" 2 dlugie.txt
check_tail "linie dłuższe niż blok, N=3" 3 dlugie.txt
seq 1 200000 > duzy.txt
check_tail "200000 linii, N=1500" 1500 duzy.txt

if truncate -s 8G ogromny.bin 2>/dev/null; then
  printf '\nprzedostatnia\nostatnia\n' >> ogromny.bin
  t0=$(date +%s%N)
  run -t 3 -- 2 ogromny.bin
  ms=$(( ($(date +%s%N) - t0) / 1000000 ))
  if [ "$TIMED_OUT" -eq 0 ] && [ "$(cat "$OUT")" = "przedostatnia
ostatnia" ]; then pass "plik 8 GB (rzadki): czytany od końca ($ms ms)"
  elif [ "$TIMED_OUT" -eq 1 ]; then fail "plik 8 GB (rzadki): czytany od końca" "$(_koniec_programu)"
  else
    printf 'przedostatnia\nostatnia\n' > exp
    mapfile -t d < <(_tabela exp "$OUT" "Twój program")
    fail "plik 8 GB (rzadki): czytany od końca" "stdout różni się od oczekiwanego:" "${d[@]}"
  fi
else
  echo "   (pominięto test pliku 8 GB: truncate nie działa w tym katalogu)"
fi

run -t 5 -- 3 nie_ma.txt
check_code_nonzero "nieistniejący plik: błąd"

summary
