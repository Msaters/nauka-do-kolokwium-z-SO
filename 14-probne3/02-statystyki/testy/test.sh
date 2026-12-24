#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_banned "program nie używa sleep ani pokrewnych" sleep usleep nanosleep clock_nanosleep

mkfifo alfa beta gamma
bg_start alfa beta gamma
sleep 0.3
fifo_write beta 'pierwsza\n'
expect_now "linia z beta od razu" "beta: pierwsza"
fifo_write alfa 'a1\na2\n'
expect_now "dwie linie jednym zapisem" "beta: pierwsza
alfa: a1
alfa: a2"
kill -USR1 "$BG_PID" 2>/dev/null
expect_now "SIGUSR1: statystyka w kolejności argumentów" "beta: pierwsza
alfa: a1
alfa: a2
statystyka: alfa=2 beta=1 gamma=0"
check_idle "brak aktywnego czekania" "$BG_PID"
fifo_write gamma 'g\n'
fifo_write gamma 'h\n'
sleep 0.2
kill -USR1 "$BG_PID" 2>/dev/null
expect_now "kolejni piszący do gamma" "beta: pierwsza
alfa: a1
alfa: a2
statystyka: alfa=2 beta=1 gamma=0
gamma: g
gamma: h
statystyka: alfa=2 beta=1 gamma=2"
for i in $(seq 1 30); do fifo_write alfa "x$i\n"; done
sleep 0.3
kill -TERM "$BG_PID" 2>/dev/null
bg_wait 2; bg_close
check_code "SIGTERM: kod 0" 0
if [ "$(tail -n 1 "$OUT")" = "statystyka: alfa=32 beta=1 gamma=2" ] && [ "$(grep -c '^alfa: x' "$OUT")" -eq 30 ]; then
  pass "30 linii do alfa, SIGTERM: końcowa statystyka"
else
  fail "30 linii do alfa, SIGTERM: końcowa statystyka" "ostatnia linia: oczekiwano „statystyka: alfa=32 beta=1 gamma=2”, jest $(_linia "$OUT" "$")" "linii „alfa: x…”: $(grep -c '^alfa: x' "$OUT") (oczekiwano 30)"
fi

mkfifo jedna
bg_start jedna
sleep 0.3
kill -TERM "$BG_PID" 2>/dev/null
bg_wait 2; bg_close
check_out_str "jedna kolejka, od razu SIGTERM" "statystyka: jedna=0"
check_no_leftovers "nie zostaje żaden proces"

summary
