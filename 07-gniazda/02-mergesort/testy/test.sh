#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

gen() { # gen n -> n i n losowych liczb
  awk -v n=$1 -v seed=$2 'BEGIN { srand(seed); print n; for (i = 0; i < n; i++) print int(rand() * 2000001) - 1000000 }'
}

for n in 1 2 3 10 100 1000; do
  gen $n $n > in
  tail -n +2 in | sort -n > exp
  run -t 30 -i in --
  check_out "n=$n" exp
done
check_code "kod 0" 0
check_no_leftovers "po zakończeniu wszystkie procesy pogrzebane"

printf '5\n3 3 1\n1 3\n' > in
run -t 5 -i in --
check_out_str "powtórzenia i liczby w jednej linii" "1
1
3
3
3"

printf '0\n' > in
run -t 5 -i in --
check_out_str "n=0" ""

# deskryptory w trakcie dzialania: kazdy proces ma najwyzej 0,1,2 + 3 gniazda
bg_start
feed '16\n'
for i in 16 15 14 13 12 11 10 9 8 7; do feed "$i\n"; done
sleep 0.5
maxfd=0; worst=""
for p in $(pgrep -f -- "^$PROG( |$)"); do
  c=$(ls /proc/$p/fd 2>/dev/null | wc -l)
  if [ "$c" -gt "$maxfd" ]; then maxfd=$c; worst="proces $p ma $c otwartych deskryptorów: $(open_fds $p)"; fi
done
for i in 6 5 4 3 2 1; do feed "$i\n"; done
bg_close
bg_wait 10
if [ "$maxfd" -le 6 ]; then pass "każdy proces trzyma najwyżej 6 deskryptorów (zamyka zbędne gniazda)"
else fail "każdy proces trzyma najwyżej 6 deskryptorów" "$worst"; fi
seq 1 16 > exp
check_out "dane podawane w trakcie: wynik" exp

summary
