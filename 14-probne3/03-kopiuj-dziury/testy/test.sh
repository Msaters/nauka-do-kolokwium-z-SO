#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

truncate -s 1M .probe 2>/dev/null
HOLES=0; [ "$(stat -c %b .probe 2>/dev/null)" = "0" ] && HOLES=1

check_copy() { # check_copy <opis> <zrodlo> <max zajetych KiB>
  rm -f cel
  run -t 5 -- "$2" cel
  check_file "$1: ta sama zawartosc" "$2" cel
  if [ "$(stat -c %s "$2")" = "$(stat -c %s cel 2>/dev/null)" ]; then pass "$1: ten sam rozmiar"
  else fail "$1: ten sam rozmiar" "zrodlo $(stat -c %s "$2"), cel $(stat -c %s cel 2>/dev/null)"; fi
  if [ "$HOLES" -eq 1 ]; then
    local kb=$(( $(stat -c %b cel) * 512 / 1024 ))
    if [ "$kb" -le "$3" ]; then pass "$1: na dysku najwyzej $3 KiB (jest $kb)"
    else fail "$1: na dysku najwyzej $3 KiB" "cel zajmuje $kb KiB, oczekiwano najwyzej $3 KiB (zapisujesz bloki zer?)"; fi
  fi
}

printf 'poczatek' > z1; truncate -s 1000000 z1; printf 'koniec' >> z1
check_copy "plik z dziura w srodku" z1 16
check_code "kod 0" 0

{ printf 'A'; head -c 409599 /dev/zero; } > z2
check_copy "zera zapisane naprawde (nie dziura) tez staja sie dziura" z2 16

{ printf 'dane'; head -c 50000 /dev/zero; } > z3
check_copy "zera na samym koncu (ftruncate)" z3 8

head -c 300000 /dev/urandom > z4
check_copy "same dane, bez zer" z4 400

printf 'krotki' > z5
check_copy "plik krotszy niz blok" z5 8
: > z6
check_copy "pusty plik" z6 4

chmod 640 z5
rm -f cel
run -t 5 -- z5 cel
if [ "$(stat -c %a cel)" = "640" ]; then pass "prawa dostepu jak w zrodle (640)"
else fail "prawa dostepu jak w zrodle (640)" "cel ma $(stat -c %a cel)"; fi
head -c 200000 /dev/urandom > cel
run -t 5 -- z1 cel
check_file "istniejacy, dluzszy CEL jest nadpisywany" z1 cel
run -t 5 -- nie_ma cel2
check_code_nonzero "nieistniejace zrodlo: blad"

summary
