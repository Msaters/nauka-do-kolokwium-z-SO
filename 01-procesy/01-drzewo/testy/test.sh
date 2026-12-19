#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

expected() {
  local n=$1 i
  echo "start $n"
  for ((i = 0; i < n; i++)); do
    if ((i % 4 == 3)); then echo "dziecko $i: signal 10"; else echo "dziecko $i: exit $(((i * i) % 256))"; fi
  done
  echo "koniec"
}

for n in 1 5 12 50; do
  expected $n > exp
  run -t 3 -- $n
  check_out "N=$n (stdout do pliku: 'start' tylko raz?)" exp
done
check_code "kod wyjscia 0" 0

# stdout do rury -- tez pelne buforowanie
expected 8 > exp
run_pipe -t 3 -- 8
check_out "N=8, stdout do rury" exp

run -- 0
check_code_nonzero "N=0: blad"
run -- 51
check_code_nonzero "N=51: blad"
run -- abc
check_code_nonzero "N=abc: blad"
run --
check_code_nonzero "brak argumentu: blad"

summary
