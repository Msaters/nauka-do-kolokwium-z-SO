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
is_now "brak: znaki widać od razu, bez końca linii" 'AB'
feed 'c\n'
is_now "brak: reszta linii" 'ABC\n'
bg_close; bg_wait 3
check_out_str "brak: koniec bez powtórzeń" "ABC
dziecko: 4
rodzic: koniec"
check_code "kod 0" 0

bg_start linie
sleep 0.2
feed 'ab'
still "linie: niedokończona linia jeszcze niewidoczna" ''
feed 'c\n'
is_now "linie: cała linia widać od razu po \\n" 'ABC\n'
feed 'de'
still "linie: kolejny kawałek bez \\n czeka" 'ABC\n'
bg_close; bg_wait 3
check_out_str "linie: ostatnia linia bez \\n wypisana raz (fflush przed fork)" "ABC
DEdziecko: 6
rodzic: koniec"

bg_start pelne
sleep 0.2
feed 'abc\nxyz\n'
still "pełne: nic nie widać przed zapełnieniem bufora" ''
bg_close; bg_wait 3
check_out_str "pełne: na końcu wszystko, bez powtórzeń" "ABC
XYZ
dziecko: 8
rodzic: koniec"

bg_start pelne
sleep 0.2
feed "$(head -c 5000 /dev/zero | tr '\0' 'a')"
sleep 0.4
sz=$(stat -c %s "$OUT")
if [ "$sz" -eq 4096 ]; then pass "pełne: po 5000 znakach na wyjściu dokładnie 4096 bajtów"
else fail "pełne: po 5000 znakach na wyjściu dokładnie 4096 bajtów" "jest $sz bajtów"; fi
bg_close; bg_wait 3
{ head -c 5000 /dev/zero | tr '\0' 'A'; printf 'dziecko: 5000\nrodzic: koniec\n'; } > exp
check_out "pełne: 5000 znaków, potem dziecko i rodzic" exp

run_pipe -- linie < /dev/null
check_out_str "stdout do rury, puste wejście" "dziecko: 0
rodzic: koniec"
check_no_leftovers "nie zostaje żaden proces"

summary
