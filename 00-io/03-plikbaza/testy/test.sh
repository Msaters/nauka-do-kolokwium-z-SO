#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"
copy_files

printf 'size\nwrite 0 Ala ma kota\nsize\nread 0 3\nread 4 100\nread 50 5\nappend !\nread 0 100\n' > in1
run -i in1 -- nowy.txt
check_out_str "nowy plik: size, write, read, append" "0
ok 11
11
Ala
ma kota

ok 1
Ala ma kota!"
printf 'Ala ma kota!' > exp_plik
check_file "nowy plik: zawartosc na dysku" exp_plik nowy.txt

printf 'size\nread 6 5\nwrite 6 DRUGA\nread 0 14\n' > in2
run -i in2 -- dane.txt
check_out_str "istniejacy plik nie jest czyszczony przy otwarciu" "41
pierw
ok 5
linia DRUGAsza"

printf 'write 10000 X\nsize\nread 9998 3\n' > in3
run -i in3 -- dziura.bin
printf 'ok 1\n10001\n\0\0X\n' > exp3
check_out "zapis za koncem pliku tworzy dziure (bajty zerowe)" exp3

printf 'read -1 5\nread 0 0\nread 0 5000\nread 0\nfoo\nwrite 5\nwrite x abc\nsize extra\nappend\n\nsize\n' > in4
run -i in4 -- dane.txt
check_out_str "niepoprawne polecenia: nic na stdout, program dziala dalej" "41"

bg_start inter.txt
feed 'write 0 abc\n'
expect_now "odpowiedz od razu po poleceniu (write)" "ok 3"
feed 'read 0 3\n'
expect_now "odpowiedz od razu po poleceniu (read)" "ok 3
abc"
bg_close
bg_wait 3
check_code "EOF na stdin: kod 0" 0

run --
check_code_nonzero "brak argumentu: kod bledu"
run -- nie/ma/takiego/katalogu.txt
check_code_nonzero "nie da sie otworzyc pliku: kod bledu"

summary
