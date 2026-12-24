#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"
copy_files
gcc -o leaky "$(tfile leaky.c)" || { fail "kompilacja leaky.c" ""; summary; exit 1; }
gcc -DNAPRAWIONY -o leaky_naprawiony "$(tfile leaky.c)"
here=$(pwd -P)

{ timeout 5 ./leaky "$PROG" > "$OUT" 2> "$ERR"; } 2>/dev/null; CODE=$?; TIMED_OUT=0
{
  echo "File descriptor 50 is '$here/notatki.txt' file!"
  cat notatki.txt
  echo "File descriptor $(grep -o 'File descriptor [0-9]*' "$OUT" | tail -1 | awk '{print $3}') is '$here/mypasswd' file!"
  cat mypasswd
} > exp
check_out "leaky -> innocent: oba wycieknięte pliki, w całości, rosnąco po numerze" exp
check_code "kod 0" 0

num=$(grep -o 'File descriptor [0-9]*' "$OUT" | tail -1 | awk '{print $3}')
if [ -n "$num" ] && [ "$num" -ge 100 ] && [ "$num" -lt 900 ]; then pass "znaleziony deskryptor o losowym numerze ($num)"
else fail "znaleziony deskryptor o losowym numerze" "nie znaleziono deskryptora mypasswd (100..899)"; fi

{ timeout 5 ./leaky "$PROG" > out2 2> /dev/null; } 2>/dev/null
if grep -q "$here/mypasswd" out2 && grep -qx 'root:$6$Xb3k9$abcdefghijklmnopqrstuv:0:0:root:/root:/bin/bash' out2; then
  pass "drugie uruchomienie (inny numer deskryptora), pełna pierwsza linia mimo przesuniętego kursora"
else fail "drugie uruchomienie" "brak pełnej zawartości mypasswd"; fi

{ timeout 5 ./leaky_naprawiony "$PROG" > "$OUT" 2> "$ERR"; } 2>/dev/null; CODE=$?
{ echo "File descriptor 50 is '$here/notatki.txt' file!"; cat notatki.txt; } > exp
check_out "leaky z FD_CLOEXEC na mypasswd: wycieka już tylko notatki.txt" exp

run --
check_out_str "uruchomiony bez ofiary: brak dodatkowych plików, nic nie wypisuje" ""

summary
