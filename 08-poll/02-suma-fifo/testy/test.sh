#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_banned "program nie używa sleep ani pokrewnych" sleep usleep nanosleep clock_nanosleep

mkfifo 1.txt 2.txt 3.txt

bg_start
sleep 0.2
fifo_write 1.txt '5\n'
expect_now "echo 5 > 1.txt: suma od razu" "5"
fifo_write 3.txt '10\n'
expect_now "echo 10 > 3.txt (do 2.txt nikt jeszcze nie pisał)" "5
15"
fifo_write 2.txt '-20\n'
expect_now "liczba ujemna w 2.txt" "5
15
-5"
check_idle "brak aktywnego czekania po odejściu piszących" "$BG_PID"
fifo_write 2.txt '1\n2\n3\n'
expect_now "trzy liczby jednym zapisem: trzy sumy" "5
15
-5
-4
-2
1"
fifo_write 1.txt '1000000000\n'
fifo_write 2.txt '1000000000\n'
fifo_write 3.txt '1000000000\n'
expect_now "suma większa niż int" "5
15
-5
-4
-2
1
1000000001
2000000001
3000000001"
exec 8<> 3.txt
printf '7\n' >&8
expect_now "piszący trzyma kolejkę otwartą" "5
15
-5
-4
-2
1
1000000001
2000000001
3000000001
3000000008"
check_idle "brak aktywnego czekania (piszący otwarty, nic nie pisze)" "$BG_PID"
exec 8>&-
kill -0 "$BG_PID" 2>/dev/null && pass "program nadal działa" || fail "program nadal działa" "program zakończył się sam, choć nikt go nie zabił"
kill "$BG_PID" 2>/dev/null; bg_wait 2
check_no_leftovers "po SIGTERM nie zostaje żaden proces"

# duzo liczb, kazda przez osobne otwarcie kolejki, na przemian do 1, 2, 3
bg_start
sleep 0.2
exp=0
for i in $(seq 1 60); do
  f=$(( (i % 3) + 1 )).txt
  fifo_write "$f" "$i\n"
  exp=$((exp + i))
done
for i in $(seq 20); do [ "$(wc -l < "$OUT")" -ge 60 ] && break; sleep 0.05; done
last=$(tail -n 1 "$OUT")
if [ "$(wc -l < "$OUT")" -eq 60 ] && [ "$last" = "$exp" ]; then
  pass "60 liczb na przemian do trzech kolejek: ostatnia suma $exp"
else
  fail "60 liczb na przemian do trzech kolejek" "oczekiwano 60 linii i ostatniej sumy $exp, jest $(wc -l < "$OUT") linii, ostatnia: $last"
fi
kill "$BG_PID" 2>/dev/null; bg_wait 2

summary
