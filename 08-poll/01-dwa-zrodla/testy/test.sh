#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_banned "program nie używa sleep ani pokrewnych" sleep usleep nanosleep clock_nanosleep

mkfifo kanal

run -t 3 --
if [ "$TIMED_OUT" -eq 1 ]; then
  fail "puste stdin, nikt nie pisze do kanału: od razu koniec" \
    "program się zawiesił"
else
  check_out_str "puste stdin, nikt nie pisze do kanału: od razu koniec" "koniec"
  check_code "kod 0" 0
fi

bg_start
sleep 0.2
feed 'ala\n'
expect_now "linia ze stdin od razu" "[stdin] ala"
fifo_write kanal 'hej\n'
expect_now "linia z kanału od razu" "[stdin] ala
[kanal] hej"
fifo_write kanal 'drugi piszacy\n'
expect_now "drugi piszący do kanału" "[stdin] ala
[kanal] hej
[kanal] drugi piszacy"
check_idle "brak aktywnego czekania po zamknięciu kanału przez piszących" "$BG_PID"
feed 'ma kota\n'
expect_now "znowu stdin" "[stdin] ala
[kanal] hej
[kanal] drugi piszacy
[stdin] ma kota"
check_idle "brak aktywnego czekania (stdin otwarte, nic nie przychodzi)" "$BG_PID"
exec 8<> kanal
printf 'staly piszacy\n' >&8
expect_now "piszący, który nie zamyka kanału" "[stdin] ala
[kanal] hej
[kanal] drugi piszacy
[stdin] ma kota
[kanal] staly piszacy"
exec 8>&-
bg_close
bg_wait 3
check_out_str "EOF na stdin: koniec" "[stdin] ala
[kanal] hej
[kanal] drugi piszacy
[stdin] ma kota
[kanal] staly piszacy
koniec"
check_code "kod 0" 0

seq 1 2000 > dane
run -t 3 -i dane --
# stdin z pliku moze przyjsc w kilku porcjach -- usuwamy powtorzone prefiksy
sed 's/\[stdin\] //g' "$OUT" > out2
{ cat dane; echo koniec; } > exp2
if cmp -s exp2 out2 && head -c 8 "$OUT" | grep -q '^\[stdin\] '; then
  pass "stdin z pliku (ok. 9 KB), potem koniec"
else
  mapfile -t d < <(_tabela exp2 out2 "Twój program")
  fail "stdin z pliku (ok. 9 KB), potem koniec" "stdout po usunięciu napisów [stdin] różni się od oczekiwanego:" "${d[@]}"
fi

summary
