#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

# Oczekiwane drzewo liczone w bashu: sortowanie bajtowe (jak strcmp), dowiazania bez wchodzenia.
exp_drzewo() { # exp_drzewo <katalog> <wciecie>
  local d="$1" w="$2" n
  local -a nazwy=()
  if [ -r "$d" ] && [ -x "$d" ]; then
    mapfile -d '' -t nazwy < <(find "$d" -mindepth 1 -maxdepth 1 -printf '%f\0' | LC_ALL=C sort -z)
  fi
  for n in "${nazwy[@]}"; do
    if [ -L "$d/$n" ]; then echo "$w$n -> $(readlink -- "$d/$n")"; P=$((P + 1))
    elif [ -d "$d/$n" ]; then echo "$w$n/"; K=$((K + 1)); exp_drzewo "$d/$n" "$w  "
    else echo "$w$n"; P=$((P + 1)); fi
  done
}
expected() { K=0; P=0; echo "$1"; exp_drzewo "$1" "  "; echo "katalogi: $K, pliki: $P"; }
check_tree() { # check_tree <opis> <katalog>
  expected "$2" > exp
  run -t 5 -- "$2"
  check_out "$1" exp
}

mkdir -p d1/b/c d1/pusty d1/z_kat/.git
echo a > d1/a.txt; echo m > d1/Makefile; echo r > d1/README; : > d1/.ukryty
echo d > d1/b/c/d.txt; : > d1/b/e; echo ref > d1/z_kat/.git/HEAD; : > d1/B.TXT
check_tree "podkatalogi, pliki z kropką i wielkie litery (kolejność jak strcmp)" d1
check_code "kod 0" 0

mkdir d2; echo a > d2/a
ln -s a d2/link_plik; ln -s ../d1/b d2/link_kat; ln -s /nie/ma/takiego d2/zerwany; ln -s . d2/petla
check_tree "dowiązania: wypisane z celem, katalog przez dowiązanie nie jest odwiedzany" d2

mkdir d3
check_tree "pusty katalog" d3

mkdir d4; mkfifo d4/kolejka; : > d4/bez_praw; chmod 000 d4/bez_praw; echo x > d4/zwykly
check_tree "kolejka fifo i plik bez praw to zwykłe wpisy" d4

check_tree "ścieżka z ./ i ukośnikiem na końcu (pierwsza linia bez zmian)" ./d1/

p=d5; for i in $(seq 40); do p="$p/poziom$i"; done; mkdir -p "$p"; echo dno > "$p/dno.txt"
check_tree "40 poziomów zagłębienia" d5

mkdir d6; mkdir d6/a_otwarty d6/b_zamkniety d6/c_otwarty
echo 1 > d6/a_otwarty/x; echo 2 > d6/b_zamkniety/tajny; echo 3 > d6/c_otwarty/y
chmod 000 d6/b_zamkniety
check_tree "katalog bez praw: wypisany bez zawartości, reszta dalej" d6
[ "$(id -u)" -eq 0 ] && echo "   (uruchomiono jako root: katalog bez praw da się otworzyć, więc ten przypadek nie jest naprawdę sprawdzony)"
chmod 700 d6/b_zamkniety

# Kazdy otwarty katalog musi zostac zamkniety: przy limicie 128 deskryptorow 300 katalogow by go przekroczylo.
mkdir d7; for i in $(seq -w 300); do mkdir "d7/k$i"; : > "d7/k$i/plik"; done
ulimit -S -n 128
check_tree "300 podkatalogów przy limicie 128 otwartych plików" d7

echo tekst > plik.txt
run -t 5 -- plik.txt
check_code_nonzero "plik zamiast katalogu: błąd"
run -t 5 -- nie_ma_takiego
check_code_nonzero "nieistniejący katalog: błąd"

summary
