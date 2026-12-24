#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_banned "program nie używa sleep ani pokrewnych" sleep usleep nanosleep clock_nanosleep

send() { kill -"$1" "$BG_PID" 2>/dev/null; sleep 0.03; }

bg_start
expect_now "wypisuje 'gotowy' po starcie" "gotowy"
for i in 1 2 3 4 5; do send USR1; done
send USR2
expect_now "5 x SIGUSR1, potem SIGUSR2" "gotowy
usr1: 5"

c0=$(cpu_ticks "$BG_PID"); sleep 1; c1=$(cpu_ticks "$BG_PID")
if [ $((c1 - c0)) -le 3 ]; then pass "brak aktywnego czekania (CPU w 1 s bezczynności: $((c1 - c0)) tików)"
else fail "brak aktywnego czekania" "w 1 s bezczynności program zużył $((c1 - c0)) tików CPU"; fi

for i in 1 2 3; do send USR1; done
send USR2
expect_now "kolejne 3 x SIGUSR1 i SIGUSR2" "gotowy
usr1: 5
usr1: 8"
send USR2
expect_now "SIGUSR2 bez nowych SIGUSR1" "gotowy
usr1: 5
usr1: 8
usr1: 8"
send TERM
bg_wait 2
check_out_str "SIGTERM kończy program" "gotowy
usr1: 5
usr1: 8
usr1: 8
koniec: 8"
check_code "kod 0 po SIGTERM (obsłużony, nie zabity)" 0

# drugi przebieg: od razu SIGTERM
bg_start
expect_now "drugi przebieg: gotowy" "gotowy"
send TERM
bg_wait 2
check_out_str "SIGTERM bez żadnych SIGUSR1" "gotowy
koniec: 0"

summary
