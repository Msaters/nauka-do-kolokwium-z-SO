#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"
copy_files

run -t 5 -- obraz.img
check_out "obraz.img: bloki 1 KiB, 4 grupy" "$(tfile oczekiwane1.txt)"
check_code "kod 0" 0

run -t 5 -- obraz2.img
check_out "obraz2.img: bloki 4 KiB (s_first_data_block = 0), i-węzły po 256 B" "$(tfile oczekiwane2.txt)"

cp obraz.img etykieta.img
printf 'ABCDEFGHIJKLMNOP' | dd of=etykieta.img bs=1 seek=$((1024 + 120)) conv=notrunc status=none
run -t 5 -- etykieta.img
if [ "$(head -n 1 "$OUT")" = "etykieta: ABCDEFGHIJKLMNOP" ]; then pass "etykieta 16 znaków bez '\\0' na końcu"
else fail "etykieta 16 znaków bez '\\0' na końcu" "pierwsza linia: oczekiwano „etykieta: ABCDEFGHIJKLMNOP”, jest $(_linia "$OUT" 1)"; fi

head -c 1048576 /dev/zero > zera.img
run -t 5 -- zera.img
check_code_nonzero "same zera (zły magic): błąd"
check_out_str "same zera: nic na stdout" ""

printf 'krotki' > krotki.img
run -t 5 -- krotki.img
check_code_nonzero "plik krótszy niż superblok: błąd"

run -t 5 -- nie_ma.img
check_code_nonzero "nieistniejący obraz: błąd"

summary
