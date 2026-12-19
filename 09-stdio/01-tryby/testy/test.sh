#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

# is_now <nazwa> <tekst w formacie printf %b> -- czeka do 1 s, az stdout bedzie dokladnie taki
is_now() {
  printf '%b' "$2" > "$WORK/.exp"
  local i
  for i in $(seq 20); do cmp -s "$WORK/.exp" "$OUT" && { pass "$1"; return; }; sleep 0.05; done
  fail "$1" "oczekiwano: '$(cat -A "$WORK/.exp" | tr '\n' ' ')'" "jest:       '$(cat -A "$OUT" | tr '\n' ' ')'"
}
# still <nazwa> <tekst> -- przez 0.4 s stdout ma pozostac dokladnie taki (nic nie moze dojsc)
still() {
  sleep 0.4
  printf '%b' "$2" > "$WORK/.exp"
  if cmp -s "$WORK/.exp" "$OUT"; then pass "$1"
  else fail "$1" "oczekiwano: '$(cat -A "$WORK/.exp" | tr '\n' ' ')'" "jest:       '$(cat -A "$OUT" | tr '\n' ' ')'"; fi
}

bg_start brak
sleep 0.2
feed 'ab'
is_now "brak: znaki widac od razu, bez konca linii" 'AB'
feed 'c\n'
is_now "brak: reszta linii" 'ABC\n'
bg_close; bg_wait 3
check_out_str "brak: koniec bez powtorzen" "ABC
dziecko: 4
rodzic: koniec"
check_code "kod 0" 0

bg_start linie
sleep 0.2
feed 'ab'
still "linie: niedokonczona linia jeszcze niewidoczna" ''
feed 'c\n'
is_now "linie: cala linia widac od razu po \\n" 'ABC\n'
feed 'de'
still "linie: kolejny kawalek bez \\n czeka" 'ABC\n'
bg_close; bg_wait 3
check_out_str "linie: ostatnia linia bez \\n wypisana raz (fflush przed fork)" "ABC
DEdziecko: 6
rodzic: koniec"

bg_start pelne
sleep 0.2
feed 'abc\nxyz\n'
still "pelne: nic nie widac przed zapelnieniem bufora" ''
bg_close; bg_wait 3
check_out_str "pelne: na koncu wszystko, bez powtorzen" "ABC
XYZ
dziecko: 8
rodzic: koniec"

bg_start pelne
sleep 0.2
feed "$(head -c 5000 /dev/zero | tr '\0' 'a')"
sleep 0.4
sz=$(stat -c %s "$OUT")
if [ "$sz" -eq 4096 ]; then pass "pelne: po 5000 znakach na wyjsciu dokladnie 4096 bajtow"
else fail "pelne: po 5000 znakach na wyjsciu dokladnie 4096 bajtow" "jest $sz bajtow (zly rozmiar bufora?)"; fi
bg_close; bg_wait 3
{ head -c 5000 /dev/zero | tr '\0' 'A'; printf 'dziecko: 5000\nrodzic: koniec\n'; } > exp
check_out "pelne: 5000 znakow, potem dziecko i rodzic" exp

run_pipe -- linie < /dev/null
check_out_str "stdout do rury, puste wejscie" "dziecko: 0
rodzic: koniec"
check_no_leftovers "nie zostaje zaden proces"

summary
