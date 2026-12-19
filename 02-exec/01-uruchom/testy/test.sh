#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

run -- true
check_out_str "true" "exit 0"
check_code "true: kod 0" 0

run -- false
check_out_str "false" "exit 1"
check_code "false: kod 1" 1

run -- sh -c 'exit 42'
check_out_str "sh -c 'exit 42' (argumenty przekazane dalej)" "exit 42"
check_code "kod wyjscia taki jak dziecka (42)" 42

run -- echo ala ma kota
check_out_str "echo ala ma kota (wyjscie dziecka przed komunikatem rodzica)" "ala ma kota
exit 0"

run -- sh -c 'kill -9 $$'
check_out_str "dziecko zabite SIGKILL" "signal 9"
check_code "kod 128+9" 137

run -- sh -c 'kill -TERM $$'
check_out_str "dziecko zabite SIGTERM" "signal 15"

run -- nie_ma_takiego_programu_xyz
check_out_str "nieistniejacy program" "exit 127"

FOO=bar_z_testu run -- sh -c 'echo $FOO'
check_out_str "srodowisko przekazane do dziecka" "bar_z_testu
exit 0"

printf 'dane ze stdin\n' > in
run -i in -- cat
check_out_str "stdin przekazany do dziecka" "dane ze stdin
exit 0"

run --
check_code_nonzero "brak argumentow: blad"

summary
