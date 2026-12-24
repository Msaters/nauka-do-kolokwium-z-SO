#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_banned "program nie używa sleep ani pokrewnych" sleep usleep nanosleep clock_nanosleep

expected() {
  local n=$1 r=$2 k i
  for ((k = 1; k <= r; k++)); do
    echo "rodzic: runda $k"
    for ((i = n - 1; i >= 0; i--)); do echo "dziecko $i: pilka"; done
  done
  echo "rodzic: koniec"
}

for args in "1 1" "3 2" "5 3" "10 5"; do
  expected $args > exp
  run -t 3 -- $args
  check_out "N R = $args" exp
done
check_code "kod 0" 0
check_no_leftovers "po zakończeniu wszystkie dzieci pogrzebane"

# wielokrotne uruchomienie -- wyscig (pilka przed sigsuspend) wychodzi losowo
ok=1
expected 8 20 > exp
for i in $(seq 10); do
  run -t 3 -- 8 20
  cmp -s exp "$OUT" || { ok=0; break; }
done
if [ $ok -eq 1 ]; then pass "10 przebiegów N=8 R=20 bez zgubionej piłki"
else
  if [ "$TIMED_OUT" -eq 1 ]; then fail "10 przebiegów N=8 R=20 bez zgubionej piłki" "przebieg $i z 10: $(_koniec_programu)"
  else
    mapfile -t d < <(_tabela exp "$OUT" "Twój program")
    fail "10 przebiegów N=8 R=20 bez zgubionej piłki" "przebieg $i z 10: stdout różni się od oczekiwanego:" "${d[@]}"
  fi
fi
check_no_leftovers "po zakończeniu wszystkie dzieci pogrzebane (N=8)"

run_pipe -t 3 -- 3 2
expected 3 2 > exp
check_out "stdout do rury" exp


summary
