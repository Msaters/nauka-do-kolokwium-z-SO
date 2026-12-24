#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_banned "program nie używa sleep ani pokrewnych" sleep usleep nanosleep clock_nanosleep

mkfifo liczby

# czeka (do $2 s), az na wyjsciu bedzie co najmniej $1 linii
wait_lines() {
  local i
  for i in $(seq $(( ${2:-2} * 50 ))); do
    [ "$(wc -l < "$OUT")" -ge "$1" ] && return 0
    sleep 0.02
  done
  return 1
}

bg_start 300
t0=$(date +%s%N)
wait_lines 1 2
t1=$(date +%s%N)
ms=$(( (t1 - t0) / 1000000 ))
if [ "$(sed -n 1p "$OUT")" = "okres 1: cisza" ] && [ "$ms" -ge 200 ] && [ "$ms" -le 700 ]; then
  pass "po ok. 300 ms: okres 1: cisza (było po $ms ms)"
else
  fail "po ok. 300 ms: okres 1: cisza" "pierwsza linia: oczekiwano „okres 1: cisza” po 200–700 ms, jest $(_linia "$OUT" 1) po $ms ms"
fi

# zaraz po poczatku okresu 2 dwie liczby
fifo_write liczby '5\n'
fifo_write liczby '7\n'
wait_lines 2 2
check_line() {
  if [ "$(sed -n "$1p" "$OUT")" = "$2" ]; then pass "$3"
  else fail "$3" "linia $1: oczekiwano „$2”, jest $(_linia "$OUT" "$1")"; fi
}
check_line 2 "okres 2: suma 12" "dwie liczby w okresie 2: suma 12"
fifo_write liczby '5\n-5\n'
wait_lines 3 2
check_line 3 "okres 3: suma 0" "5 i -5: suma 0, a nie cisza"
wait_lines 4 2
check_line 4 "okres 4: cisza" "okres 4 bez liczb: cisza"

# liczby co 100 ms przez ok. 1.5 s: okresy musza nadal plynac co 300 ms
before=$(wc -l < "$OUT")
total=0
for i in $(seq 1 15); do
  fifo_write liczby "$i\n"; total=$((total + i))
  sleep 0.1
done
new=$(( $(wc -l < "$OUT") - before ))
# poczekaj na koniec biezacego okresu, zeby ostatnie liczby trafily do jakiegos wiersza
wait_lines $((before + new + 1)) 2
got=$(tail -n +"$((before + 1))" "$OUT" | sed -n 's/^okres [0-9]*: suma //p' | awk '{ s += $0 } END { print s + 0 }')
if [ "$new" -ge 4 ] && [ "$got" = "$total" ]; then
  pass "liczby co 100 ms: okresy dalej co 300 ms ($new linii w 1.5 s), sumy razem = $total"
else
  fail "liczby co 100 ms: okresy dalej co 300 ms" \
    "linii w czasie 1.5 s wysyłania: $new (oczekiwano >= 4), suma z linii: $got, wysłano razem: $total"
fi
if awk -F'[ :]' '{ if ($2 != NR) bad = 1 } END { exit bad }' "$OUT"; then
  pass "okresy numerowane po kolei od 1"
else
  fail "okresy numerowane po kolei od 1" "początki linii na stdout: $(cut -d: -f1 "$OUT" | head -20 | tr '\n' ' ')"
fi

fifo_write liczby '3\n0\n'
bg_wait 2
last=$(tail -n 1 "$OUT")
if [ "$last" = "koniec" ]; then pass "liczba 0: koniec"; else fail "liczba 0: koniec" "ostatnia linia: oczekiwano „koniec”, jest $(_cytat "$last")"; fi
check_code "kod 0" 0

bg_start 5000
sleep 0.2
fifo_write liczby '1\n'
check_idle "brak aktywnego czekania (T = 5000 ms)" "$BG_PID"
fifo_write liczby '0\n'
bg_wait 2
check_out_str "koniec przed pierwszym okresem" "koniec"
check_no_leftovers "nie zostaje żaden proces"

summary
