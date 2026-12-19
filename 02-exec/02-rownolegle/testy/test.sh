#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

ms() { echo $(( $(date +%s%N) / 1000000 )); }

printf 'echo a\necho   b   c\n\nfalse\n' > in1
run -i in1 -- 1
check_out_str "K=1: po kolei, wynik zaraz po kazdym poleceniu (pusta linia pominieta)" "a
[1] exit 0
b c
[2] exit 0
[3] exit 1"
check_code "kod 0" 0

printf 'sleep 0.5\nsleep 0.5\nsleep 0.5\nsleep 0.5\n' > in2
t0=$(ms); run -i in2 -- 4; t1=$(ms); dt=$((t1 - t0))
sort "$OUT" > s; mv s "$OUT"
check_out_str "K=4: cztery polecenia (wyniki po posortowaniu)" "[1] exit 0
[2] exit 0
[3] exit 0
[4] exit 0"
if [ $dt -lt 900 ]; then pass "K=4: cztery sleep 0.5 dzialaja rownolegle (${dt} ms)"
else fail "K=4: cztery sleep 0.5 dzialaja rownolegle" "trwalo ${dt} ms, oczekiwano < 900 ms"; fi

t0=$(ms); run -i in2 -- 2; t1=$(ms); dt=$((t1 - t0))
if [ $dt -ge 950 ] && [ $dt -lt 1600 ]; then pass "K=2: najwyzej 2 naraz (${dt} ms)"
else fail "K=2: najwyzej 2 naraz" "trwalo ${dt} ms, oczekiwano 1000-1600 ms"; fi

printf 'sleep 0.6\nsleep 0.2\nsleep 0.4\n' > in3
run -i in3 -- 3
check_out_str "K=3: wyniki w kolejnosci konczenia sie" "[2] exit 0
[3] exit 0
[1] exit 0"

printf 'sleep 0.6\nsleep 0.1\nsleep 0.1\nsleep 0.1\n' > in4
run -i in4 -- 2
check_out_str "K=2: zwolnione miejsce od razu zajmuje nastepne polecenie" "[2] exit 0
[3] exit 0
[4] exit 0
[1] exit 0"

printf 'nie_ma_takiego_programu_xyz\necho 1 2 3 4 5 6 7 8 9 10 11 12 13 14\n' > in5
run -i in5 -- 1
check_out_str "nieistniejacy program (127) i wiele argumentow" "[1] exit 127
1 2 3 4 5 6 7 8 9 10 11 12 13 14
[2] exit 0"

cat > zabij.sh <<'EOS'
#!/bin/sh
kill -9 $$
EOS
chmod +x zabij.sh
printf './zabij.sh\n' > in6
run -i in6 -- 1
check_out_str "polecenie zabite sygnalem" "[1] signal 9"

: > in7
run -i in7 -- 3
check_out_str "puste wejscie" ""

run -i in1 -- 0
check_code_nonzero "K=0: blad"
run -i in1 -- 17
check_code_nonzero "K=17: blad"

summary
