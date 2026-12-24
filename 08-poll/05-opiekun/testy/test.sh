#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_banned "program nie używa sleep ani pokrewnych" sleep usleep nanosleep clock_nanosleep

copy_files
if ! gcc -O1 -o aplikacja aplikacja.c 2>"$WORK/.gcc"; then
  echo "nie udało się skompilować aplikacji testowej:"; cat "$WORK/.gcc"; exit 2
fi
printf 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!' > dane.txt   # 37 bajtow
for i in $(seq 120); do cat dane.txt; done > powtorzone

KONIEC="Aplikacja testowa zakonczyla dzialanie:"

check_log() { # check_log <nazwa> <plik z oczekiwanym logiem>
  if [ ! -e log ]; then fail "$1" "aplikacja testowa nie zapisała logu (plik log nie istnieje)"
  elif cmp -s "$2" log; then pass "$1"
  else
    local d
    mapfile -t d < <(_tabela "$2" log "log aplikacji")
    fail "$1" "log aplikacji testowej różni się od oczekiwanego:" "${d[@]}"
  fi
}

naglowek() { # oczekiwany poczatek logu (bez linii pid)
  printf 'maska: pusta\nSIGUSR2: ignorowany\nSIGPIPE: domyslny\nfd: 0 1 2 3\nfd3: rura do zapisu\n'
}

# --- A: polecenia read/restart, bledne polecenia, keep alive, exit ---
run -t 5 -- 100000 dane.txt ./aplikacja log r:10 r:30 restart r:5 zle r:3 razem ka:3 r:4096 exit:7
check_out_str "keep alive x3, potem kod wyjścia aplikacji" "Otrzymano Keep alive
Otrzymano Keep alive
Otrzymano Keep alive
$KONIEC exit 7"
check_code "kod 2" 2
{
  naglowek
  echo "dane: ABCDEFGHIJ"
  echo "dane: KLMNOPQRSTUVWXYZ0123456789!ABC"
  echo "dane: ABCDE"
  echo "dane: FGH"
  echo "dane: ABCD"
  printf 'dane: '; tail -c +5 powtorzone | head -c 4096; echo
} > exp_log
sed -i '/^pid: /d' log 2>/dev/null
head -n 5 log > log_head 2>/dev/null; naglowek > exp_head
if [ ! -e log ]; then fail "dziecko: pusta maska, SIGUSR2 ignorowany, SIGPIPE domyślny, tylko fd 0-3" "aplikacja testowa nie zapisała logu (plik log nie istnieje)"
elif cmp -s exp_head log_head; then pass "dziecko: pusta maska, SIGUSR2 ignorowany, SIGPIPE domyślny, tylko fd 0-3"
else
  mapfile -t d < <(_tabela exp_head log_head "log aplikacji")
  fail "dziecko: pusta maska, SIGUSR2 ignorowany, SIGPIPE domyślny, tylko fd 0-3" "początek logu aplikacji testowej różni się od oczekiwanego:" "${d[@]}"
fi
check_log "dane dla read N (od miejsca poprzedniego, z zawinięciem), restart, dwa polecenia w jednym zapisie" exp_log

# --- B: czasomierz wysyla SIGUSR1 co MS ---
t0=$(date +%s%N)
run -t 5 -- 100 dane.txt ./aplikacja log usr1:5 exit:0
ms=$(( ($(date +%s%N) - t0) / 1000000 ))
check_out_str "5 x SIGUSR1 co 100 ms, potem exit 0" "$KONIEC exit 0"
if grep -q '^usr1: 5$' log 2>/dev/null && [ "$ms" -ge 400 ] && [ "$ms" -le 2000 ]; then
  pass "aplikacja dostała 5 sygnałów SIGUSR1 w ok. 0.5 s (było $ms ms)"
else
  fail "aplikacja dostała 5 sygnałów SIGUSR1 w ok. 0.5 s" "według logu aplikacja dostała $(sed -n 's/^usr1: //p' log 2>/dev/null | tail -n 1 | grep . || echo 0) sygnałów SIGUSR1 (oczekiwano 5); całość trwała $ms ms (oczekiwano od 400 do 2000 ms)"
fi

# --- C: SIGUSR2 do opiekuna, bezczynnosc, zabicie aplikacji ---
wait_out() { # wait_out <liczba linii> -- czeka do 2 s
  local i; for i in $(seq 100); do [ "$(wc -l < "$OUT")" -ge "$1" ] && return 0; sleep 0.02; done; return 1
}
bg_start 100000 dane.txt ./aplikacja log ka:2 czekaj
wait_out 2
kill -USR2 "$BG_PID" 2>/dev/null
expect_now "SIGUSR2: linia |T|K|" "Otrzymano Keep alive
Otrzymano Keep alive
|0|2|"
check_idle "brak aktywnego czekania" "$BG_PID"
for i in 1 2 3; do kill -USR2 "$BG_PID" 2>/dev/null; sleep 0.1; done
expect_now "kolejne SIGUSR2 nie przerywają programu" "Otrzymano Keep alive
Otrzymano Keep alive
|0|2|
|0|2|
|0|2|
|0|2|"
apid=$(sed -n 's/^pid: //p' log)
kill -9 "$apid" 2>/dev/null
bg_wait 3; bg_close
if [ "$(tail -n 1 "$OUT")" = "$KONIEC signal 9" ]; then pass "aplikacja zabita SIGKILL: signal 9"
else fail "aplikacja zabita SIGKILL: signal 9" "ostatnia linia: oczekiwano „$KONIEC signal 9”, jest $(_linia "$OUT" "$")"; fi
check_code "kod 2" 2

# --- D: licznik T rosnie z czasomierzem ---
bg_start 200 dane.txt ./aplikacja log usr1:2 ka:1 czekaj
wait_out 1
kill -USR2 "$BG_PID" 2>/dev/null
for i in $(seq 50); do [ "$(wc -l < "$OUT")" -ge 2 ] && break; sleep 0.02; done
l=$(sed -n 2p "$OUT")
if [ "$l" = "|2|1|" ] || [ "$l" = "|3|1|" ]; then pass "po 2 sygnałach SIGUSR1 i keep alive: $l"
else fail "po 2 sygnałach SIGUSR1 i keep alive: |2|1|" "druga linia: oczekiwano „|2|1|” (albo „|3|1|”), jest $(_cytat "$l")"; fi
kill -TERM "$(sed -n 's/^pid: //p' log)" 2>/dev/null
bg_wait 3; bg_close
if [ "$(tail -n 1 "$OUT")" = "$KONIEC signal 15" ]; then pass "aplikacja zabita SIGTERM: signal 15"
else fail "aplikacja zabita SIGTERM: signal 15" "ostatnia linia: oczekiwano „$KONIEC signal 15”, jest $(_linia "$OUT" "$")"; fi

# --- E: aplikacja przestaje czytac (EPIPE), aplikacja nie istnieje ---
run -t 5 -- 100000 dane.txt ./aplikacja log epipe:4
check_out_str "zapis do rury bez czytelnika nie zabija opiekuna (SIGPIPE)" "$KONIEC exit 4"
run -t 5 -- 100000 dane.txt ./nie-ma-takiego-programu
check_out_str "nieistniejący program: exit 127" "$KONIEC exit 127"
check_code "kod 2" 2
run -t 5 -- 100000 dane.txt ./aplikacja log sig:11
check_out_str "aplikacja sama ginie od SIGSEGV" "$KONIEC signal 11"
check_no_leftovers "nie zostaje żaden proces opiekuna"

summary
