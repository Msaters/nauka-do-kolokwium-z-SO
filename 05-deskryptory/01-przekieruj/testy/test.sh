#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

run -- out.txt echo ala ma kota
check_out_str "stdout programu nie trafia na ekran, tylko komunikat rodzica" "exit 0"
printf 'ala ma kota\n' > exp
check_file "plik zawiera wyjście programu" exp out.txt

run -- out.txt echo nowe
printf 'nowe\n' > exp
check_file "bez -a plik jest nadpisywany (O_TRUNC)" exp out.txt

run -- -a out.txt echo dopisane
run -- -a out.txt echo jeszcze
printf 'nowe\ndopisane\njeszcze\n' > exp
check_file "-a dopisuje na końcu (O_APPEND)" exp out.txt

run -- -a nowy.txt echo x
printf 'x\n' > exp
check_file "-a tworzy plik, gdy go nie ma" exp nowy.txt
perm=$(stat -c %a nowy.txt)
if [ "$perm" = "644" ] || [ "$perm" = "$(printf '%o' $((0644 & ~0$(umask))))" ]; then pass "prawa nowego pliku 0644 (z umask)"; else fail "prawa nowego pliku 0644" "prawa pliku: oczekiwano 644, są $perm"; fi

run -- fds.txt ls /proc/self/fd
printf '0\n1\n2\n3\n' > exp
check_file "dziecko nie dostaje zbędnych deskryptorów (po dup2 trzeba zamknąć oryginał)" exp fds.txt

run -- err.txt sh -c 'echo na_stdout; echo na_stderr >&2'
printf 'na_stdout\n' > exp
check_file "przekierowany tylko stdout, nie stderr" exp err.txt

run -- out.txt sh -c 'exit 5'
check_out_str "kod wyjścia programu" "exit 5"

run -- out.txt nie_ma_takiego_programu
check_out_str "nieistniejący program: exit 127" "exit 127"

run -- nie/ma/katalogu.txt echo x
check_code "nie da się otworzyć pliku: kod 1" 1

summary
