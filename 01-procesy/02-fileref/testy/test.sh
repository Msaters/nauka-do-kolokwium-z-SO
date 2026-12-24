#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_banned "program nie używa sleep ani pokrewnych" sleep usleep nanosleep clock_nanosleep
copy_files

run -t 2 -- alfabet.txt
check_out_str "alfabet.txt" "rodzic: pozycja 0
dziecko: przeczytalo 'ABCD', pozycja 4
rodzic: pozycja 4
rodzic: przeczytal 'EFGH', pozycja 8
dziecko2: przeczytalo 'ABCD', pozycja 4
rodzic: pozycja 8"
check_code "kod 0" 0

printf '0123456789' > cyfry.txt
run_pipe -t 2 -- cyfry.txt
check_out_str "inny plik, stdout do rury (bez zdublowanych linii)" "rodzic: pozycja 0
dziecko: przeczytalo '0123', pozycja 4
rodzic: pozycja 4
rodzic: przeczytal '4567', pozycja 8
dziecko2: przeczytalo '0123', pozycja 4
rodzic: pozycja 8"

run -- nie_ma.txt
check_code "brak pliku: kod 1" 1

summary
