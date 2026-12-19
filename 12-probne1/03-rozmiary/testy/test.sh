#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

expected() { # expected <katalog> -- "SUMA SCIEZKA" dla kazdego katalogu, posortowane
  find "$1" -type d | while read -r d; do
    echo "$(find "$d" -type f -printf '%s\n' | awk '{ s += $1 } END { print s + 0 }') $d"
  done | sort
}
check_tree() { # check_tree <opis> <katalog>
  run -t 5 -- "$2"
  if [ "$TIMED_OUT" -eq 1 ]; then fail "$1" "przekroczono limit czasu (petla przez dowiazanie?)"; return; fi
  expected "$2" > exp
  sort "$OUT" > out
  if cmp -s exp out; then pass "$1"
  else
    mapfile -t df < <(diff -u --label oczekiwane --label twoje exp out | sed -n '3,12p')
    fail "$1" "roznice (linie posortowane):" "${df[@]}"
  fi
}

mkdir -p d/a/b/c d/pusty d/x
printf 'abc' > d/plik1
head -c 5000 /dev/zero > d/a/plik2
head -c 70000 /dev/zero > d/a/b/plik3
printf '1234567' > d/a/b/c/plik4
printf 'ukryty' > d/x/.ukryty
truncate -s 1000000 d/x/rzadki
check_tree "drzewo katalogow (puste, ukryte, rzadki plik liczony jako st_size)" d
check_code "kod 0" 0

ln -s .. d/a/b/petla
ln -s /etc/passwd d/x/do_passwd
ln -s plik1 d/link_do_pliku
check_tree "dowiazania symboliczne (takze petla do ..) nie sa sledzone ani liczone" d

mkfifo d/a/kolejka
check_tree "kolejka fifo nie jest liczona (i nie blokuje programu)" d

check_tree "sciezka z ukosnikiem w srodku" ./d/a
run -t 5 -- d/plik1
check_code_nonzero "plik zamiast katalogu: blad"

summary
