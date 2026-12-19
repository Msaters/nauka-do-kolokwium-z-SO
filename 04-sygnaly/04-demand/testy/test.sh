#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

printf '0x10003fc0\n0x10002010\n0x10003000\n0x10005fff\n0x1000f000\n0x10002fff\n' > in1
run -i in1 -t 3 -- 2 5
check_out_str "MAPERR, ACCERR i zapis do juz poprawionej strony" "MAPERR 0x10003000: mapuje strone
ok 0x10003fc0
ACCERR 0x10002000: odblokowuje zapis
ok 0x10002010
ok 0x10003000
ACCERR 0x10005000: odblokowuje zapis
ok 0x10005fff
MAPERR 0x1000f000: mapuje strone
ok 0x1000f000
ok 0x10002fff"
check_code "kod 0 po EOF" 0

printf '10000000\n1000ffff\n' > in2
run -i in2 -t 3 --
check_out_str "adresy bez 0x, pierwsza i ostatnia strona zakresu" "MAPERR 0x10000000: mapuje strone
ok 0x10000000
MAPERR 0x1000f000: mapuje strone
ok 0x1000ffff"

printf '0x10001000\n0x10010000\n0x10001001\n' > in3
run -i in3 -t 3 -- 1
check_out_str "adres tuz za zakresem: komunikat i koniec" "ACCERR 0x10001000: odblokowuje zapis
ok 0x10001000
poza zakresem 0x10010000"
check_code "kod jak przy zabiciu przez SIGSEGV (128+11)" 139

printf '0xfffffff\n' > in4
run -i in4 -t 3 --
check_out_str "adres tuz przed zakresem" "poza zakresem 0xfffffff"
check_code "kod 139" 139

printf '0x0\n' > in5
run -i in5 -t 3 --
check_out_str "NULL" "poza zakresem 0x0"
check_code "NULL: kod 139" 139

summary
