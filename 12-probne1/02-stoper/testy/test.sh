#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

wait_lines() { local i; for i in $(seq 100); do [ "$(wc -l < "$OUT")" -ge "$1" ] && return 0; sleep 0.02; done; return 1; }
now_ms() { echo $(( $(date +%s%N) / 1000000 )); }

bg_start 200
t0=$(now_ms)
wait_lines 2
t1=$(now_ms)
if [ "$(cat "$OUT")" = "tik 1
tik 2" ] && [ $((t1 - t0)) -ge 300 ] && [ $((t1 - t0)) -le 900 ]; then
  pass "tik 1 i tik 2 co ok. 200 ms (2 tiki po $((t1 - t0)) ms)"
else
  fail "tik 1 i tik 2 co ok. 200 ms" "po $((t1 - t0)) ms jest: $(tr '\n' '|' < "$OUT")"
fi
kill -USR1 "$BG_PID"
expect_now "SIGUSR1: pauza od razu" "tik 1
tik 2
pauza"
check_idle "w czasie pauzy proces spi" "$BG_PID"
sleep 0.2
if [ "$(wc -l < "$OUT")" -eq 3 ]; then pass "w czasie pauzy (1.2 s) brak tikow"
else fail "w czasie pauzy (1.2 s) brak tikow" "jest: $(tr '\n' '|' < "$OUT")"; fi
kill -USR1 "$BG_PID"
t2=$(now_ms)
expect_now "drugi SIGUSR1: wznowienie" "tik 1
tik 2
pauza
wznowienie"
wait_lines 5
t3=$(now_ms)
if [ "$(sed -n 5p "$OUT")" = "tik 3" ] && [ $((t3 - t2)) -ge 150 ] && [ $((t3 - t2)) -le 500 ]; then
  pass "po wznowieniu tik 3 po pelnych 200 ms (bylo $((t3 - t2)) ms)"
else
  fail "po wznowieniu tik 3 po pelnych 200 ms" "po $((t3 - t2)) ms linia 5: '$(sed -n 5p "$OUT")'"
fi
kill -INT "$BG_PID"
bg_wait 2
last=$(tail -n 1 "$OUT")
case "$last" in
  "koniec po 3 tikach"|"koniec po 4 tikach") pass "SIGINT: $last" ;;
  *) fail "SIGINT: koniec po 3 tikach" "ostatnia linia: '$last'" ;;
esac
check_code "kod 0" 0
bg_close

bg_start 100
sleep 0.05
for i in 1 2 3 4; do kill -USR1 "$BG_PID"; sleep 0.1; done
sleep 0.35
kill -INT "$BG_PID"; bg_wait 2; bg_close
if grep -qx 'koniec po [0-9]* tikach' <(tail -n 1 "$OUT") && [ "$(grep -c '^pauza$' "$OUT")" -eq 2 ] && [ "$(grep -c '^wznowienie$' "$OUT")" -eq 2 ]; then
  pass "4 x SIGUSR1 szybko po sobie: 2 pauzy i 2 wznowienia, potem koniec"
else
  fail "4 x SIGUSR1 szybko po sobie" "jest: $(tr '\n' '|' < "$OUT")"
fi
check_no_leftovers "nie zostaje zaden proces"

summary
