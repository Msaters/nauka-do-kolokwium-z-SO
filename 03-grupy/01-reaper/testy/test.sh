#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

check_banned "program nie używa sleep ani pokrewnych" sleep usleep nanosleep clock_nanosleep

for i in 1 2 3; do
  run -t 2 --
  check_out_str "przebieg $i: syn umiera, wnuk przygarnięty, zabity i pogrzebany" "glowny: syn zakonczony (exit 0)
glowny: wyslano SIGINT do grupy syna
glowny: pogrzebano wnuka (signal 2)
glowny: brak dalszych dzieci"
done
check_code "proces główny nie zabity przez SIGINT, kod 0" 0

run_pipe -t 2 --
check_out_str "stdout do rury (bez zdublowanych linii)" "glowny: syn zakonczony (exit 0)
glowny: wyslano SIGINT do grupy syna
glowny: pogrzebano wnuka (signal 2)
glowny: brak dalszych dzieci"

check_no_leftovers "po zakończeniu nie został żaden proces"

summary
