#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"
copy_files

# ustawia bit w bajcie pliku obrazu: setbit <plik> <offset bajtu> <nr bitu>
setbit() {
  local b; b=$(od -An -tu1 -j "$2" -N1 "$1" | tr -d ' ')
  printf "\\$(printf '%03o' $((b | (1 << $3))))" | dd of="$1" bs=1 seek="$2" conv=notrunc status=none
}

run -t 5 -- obraz.img
check_out "obraz.img: bloki 1 KiB, 4 grupy" "$(tfile oczekiwane1.txt)"
check_code "kod 0" 0

run -t 5 -- obraz2.img
check_out "obraz2.img: bloki 4 KiB (s_first_data_block = 0)" "$(tfile oczekiwane2.txt)"

# blok 2000 grupy 1 (bitmapa blokow w bloku 2051) oznaczony jako zajety, deskryptor bez zmian
cp obraz.img zly_blok.img; setbit zly_blok.img $((2051 * 1024 + 250)) 0
sed 's|^grupa 1: bloki 147/2048, i-wezly 15/128$|grupa 1: bloki 148/2048, i-wezly 15/128 niezgodne|; s|^razem: bloki 1070/|razem: bloki 1071/|' "$(tfile oczekiwane1.txt)" > exp
run -t 5 -- zly_blok.img
check_out "bitmapa bloków niezgodna z deskryptorem grupy 1" exp

# i-wezel 32 (ostatni w grupie 0, bitmapa i-wezlow w bloku 3) oznaczony jako zajety
cp obraz2.img zly_iwezel.img; setbit zly_iwezel.img $((3 * 4096 + 3)) 7
sed 's|^grupa 0: bloki 13/256, i-wezly 13/32$|grupa 0: bloki 13/256, i-wezly 14/32 niezgodne|; s|i-wezly 13/128$|i-wezly 14/128|' "$(tfile oczekiwane2.txt)" > exp
run -t 5 -- zly_iwezel.img
check_out "bitmapa i-węzłów niezgodna z deskryptorem grupy 0" exp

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
