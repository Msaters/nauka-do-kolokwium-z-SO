#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

for n in 2 10 100 1000 10000; do
  awk -v n=$n '$1 <= n' "$(tfile pierwsze.txt)" > exp
  run -t 30 -- $n
  check_out "N=$n ($(wc -l < exp) liczb pierwszych, w kolejnosci)" exp
done
check_code "kod 0" 0
check_no_leftovers "po zakonczeniu wszystkie procesy pogrzebane"

run_pipe -t 10 -- 500
awk '$1 <= 500' "$(tfile pierwsze.txt)" > exp
check_out "N=500, stdout do rury (bez zdublowanych wydrukow po fork)" exp

# w trakcie dzialania: brak zombie w lancuchu
bg_start 3000
sleep 0.3
z=0
for p in $(pgrep -f -- "^$PROG( |$)"); do
  [ "$(awk '{print $3}' /proc/$p/stat 2>/dev/null)" = "Z" ] && z=$((z + 1))
done
bg_close
bg_wait 30
if [ $z -eq 0 ]; then pass "w trakcie dzialania brak procesow zombie"; else fail "w trakcie dzialania brak procesow zombie" "$z zombie"; fi

run -- 1
check_code_nonzero "N=1: blad"

summary
