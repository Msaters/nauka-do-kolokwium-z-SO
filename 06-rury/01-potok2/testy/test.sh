#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

printf 'gruszka\njablko\nsliwka\nbanan\n' > owoce.txt

run -t 3 -- cat owoce.txt : sort
check_out_str "cat owoce.txt | sort" "banan
gruszka
jablko
sliwka"
check_code "kod 0" 0

run -i owoce.txt -t 3 -- sort -r : head -n 2
check_out_str "stdin rodzica trafia do pierwszego polecenia (sort -r | head -n 2)" "sliwka
jablko"

run -t 3 -- seq 1 100000 : wc -l
check_out_str "duzo danych (seq 1 100000 | wc -l)" "100000"

run -t 3 -- yes : head -n 3
check_out_str "yes | head -n 3 konczy sie (SIGPIPE dla yes, gdy head zamknie rure)" "y
y
y"
check_code "yes | head: kod jak head (0)" 0

run -t 3 -- echo abc : sh -c 'cat; exit 7'
check_out_str "kod wyjscia potoku = kod drugiego polecenia" "abc"
check_code "kod 7" 7

run -t 3 -- sh -c 'ls /proc/self/fd >&2; echo x' : sh -c 'cat > /dev/null; ls /proc/self/fd'
check_out_str "drugie polecenie ma tylko 0, 1, 2 (+ katalog ls) -- brak wycieknietych koncow rury" "0
1
2
3"
grep -v '^[0-3]$' "$ERR" > leak || true
if [ ! -s leak ]; then pass "pierwsze polecenie tez bez zbednych deskryptorow"
else fail "pierwsze polecenie tez bez zbednych deskryptorow" "dodatkowe deskryptory: $(tr '\n' ' ' < leak)"; fi

run -t 3 -- echo x :
check_code_nonzero "brak drugiego polecenia: blad"
run -t 3 -- : echo x
check_code_nonzero "brak pierwszego polecenia: blad"

summary
