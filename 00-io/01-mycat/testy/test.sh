#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_banned "dane przesyłane tylko przez read i write (bez stdio)" fopen fdopen freopen fread fgets getc fgetc getchar getline getdelim scanf fscanf printf vprintf puts putchar
copy_files

run -- a.txt
check_out "jeden plik" a.txt
check_code "jeden plik: kod 0" 0

run -- a.txt b.txt a.txt
cat a.txt b.txt a.txt > exp
check_out "kilka plików po kolei" exp

run -i b.txt --
check_out "bez argumentów czyta stdin" b.txt

run -- a.txt nie_ma_takiego_pliku b.txt
cat a.txt b.txt > exp
check_out "brakujący plik w środku: pozostałe wypisane" exp
check_code "brakujący plik w środku: kod 1" 1

mkdir katalog
run -- katalog
check_out_str "katalog: nic na stdout" ""
check_code "katalog: kod 1" 1

head -c 1048576 /dev/urandom > duzy.bin
run -- duzy.bin
check_out "plik binarny 1 MiB (bajty zerowe!)" duzy.bin

( printf 'pierwszy '; sleep 0.3; printf 'kawalek\n'; sleep 0.3; printf 'drugi\n' ) | timeout 5 "$PROG" > "$OUT" 2> "$ERR"; CODE=$?
check_out_str "stdin z rury przychodzący kawałkami" "pierwszy kawalek
drugi"

summary
