#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

for n in 1 2 3 4 5 6 8; do
  run -t 10 -- $n
  sort "$OUT" > posortowane
  if [ "$TIMED_OUT" -eq 1 ]; then
    fail "N=$n" "$(_koniec_programu)"
  elif cmp -s "$(tfile rozw_$n.txt)" posortowane; then
    pass "N=$n: $(wc -l < posortowane) rozwiązań (linie po posortowaniu)"
  else
    mapfile -t d < <(_tabela "$(tfile rozw_$n.txt)" posortowane "Twój program")
    fail "N=$n" "zbiór wypisanych linii różni się od oczekiwanego (oczekiwano $(wc -l < "$(tfile rozw_$n.txt)") linii, jest $(wc -l < "$OUT"));" \
      "porównanie po posortowaniu:" "${d[@]}"
  fi
  check_no_leftovers "N=$n: po zakończeniu nie został żaden proces"
done
check_code "kod 0" 0

if command -v strace > /dev/null; then
  strace -f -qq -e trace=fork,vfork,clone,clone3 -o trace.txt "$PROG" 6 > /dev/null 2>&1
  forks=$(grep -cE '^[0-9]+ +(fork|vfork|clone|clone3)\(' trace.txt)
  if [ "$forks" -ge 30 ]; then pass "N=6: program naprawdę tworzy procesy ($forks wywołań fork)"
  else fail "N=6: program naprawdę tworzy procesy" "tylko $forks wywołań fork/clone -- rozwiązanie ma używać fork(2)"; fi
else
  echo "   (pominięto test liczby wywołań fork: brak programu strace)"
fi


summary
