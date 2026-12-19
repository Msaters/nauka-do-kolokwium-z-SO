#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

printf 'kot\npies\nkot\nmysz\nkot\npies\n' > zwierzeta.txt

run -t 3 -- cat zwierzeta.txt
check_out "jedno polecenie (bez rury)" zwierzeta.txt

run -t 3 -- cat zwierzeta.txt : sort : uniq -c : sort -rn : head -n 1
check_out_str "5 polecen: cat | sort | uniq -c | sort -rn | head -n 1" "      3 kot"

run -i zwierzeta.txt -t 3 -- sort : uniq
check_out_str "stdin programu trafia do pierwszego polecenia" "kot
mysz
pies"

run -t 3 -- cat zwierzeta.txt : grep kot : wc -l '>' cnt.txt
check_out_str "z '> PLIK': nic na stdout" ""
printf '3\n' > exp
check_file "z '> PLIK': wynik w pliku (jak ps -ef | grep sh | wc -l > cnt)" exp cnt.txt

run -t 3 -- echo nowe '>' cnt.txt
printf 'nowe\n' > exp
check_file "'> PLIK' nadpisuje plik" exp cnt.txt

run -t 3 -- yes : cat : cat : head -n 2
check_out_str "yes | cat | cat | head -n 2 konczy sie" "y
y"

run -t 5 -- seq 1 200000 : cat : cat : cat : cat : cat : cat : wc -l
check_out_str "8 polecen, 200000 linii" "200000"

run -t 3 -- true : sh -c 'exit 3'
check_code "kod wyjscia = kod ostatniego polecenia" 3

run -t 3 -- echo a : sh -c 'cat > /dev/null; ls /proc/self/fd' : cat
check_out_str "polecenie w srodku ma tylko 0, 1, 2 (+ katalog ls)" "0
1
2
3"

run -t 3 -- echo x : : cat
check_code_nonzero "puste polecenie: blad"

summary
