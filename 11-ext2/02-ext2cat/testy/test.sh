#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"
copy_files
Z="$(tfile zrodlo)"

cat_case() { # cat_case <opis> <sciezka w obrazie>
  run -t 10 -- obraz.img "$2"
  if [ "$TIMED_OUT" -eq 1 ]; then fail "$1" "przekroczono limit czasu"; return; fi
  if cmp -s "$Z$2" "$OUT"; then pass "$1"
  else fail "$1" "zawartość różni się od pliku $2 ($(stat -c %s "$Z$2") B oczekiwano, jest $(stat -c %s "$OUT") B)" \
    "$(cmp "$Z$2" "$OUT" 2>&1 | head -1)"; fi
}

cat_case "/README.txt (mały plik, bloki bezpośrednie)" /README.txt
check_code "kod 0" 0
cat_case "/katalog/plik.txt (podkatalog)" /katalog/plik.txt
cat_case "/katalog/gleboki/a.txt (dwa poziomy)" /katalog/gleboki/a.txt
cat_case "/katalog/pusty (pusty plik)" /katalog/pusty
cat_case "/sredni.txt (116 KB: blok pośredni)" /sredni.txt
cat_case "/duzy.txt (740 KB: blok podwójnie pośredni)" /duzy.txt
cat_case "/dziury.bin (dziury w blokach bezpośrednich i pośrednich)" /dziury.bin
cat_case "/duzy_katalog/plik_o_dlugiej_nazwie_119.txt (katalog na 5 blokach, i-wezel w grupie 1)" \
  /duzy_katalog/plik_o_dlugiej_nazwie_119.txt

for d in / /katalog /katalog/gleboki /duzy_katalog; do
  run -t 10 -- obraz.img "$d"
  check_out "katalog $d: wpisy 'INO NAZWA' w kolejności z dysku" "$(tfile "ls$(echo "$d" | tr '/' '_').txt")"
done

run -t 5 -- obraz.img /link
check_out_str "/link (szybkie dowiązanie, cel w i-wezle)" "-> katalog/plik.txt"
run -t 5 -- obraz.img /dlugi_link
check_out_str "/dlugi_link (cel dłuższy niż 60 B, w bloku danych)" \
  "-> katalog/gleboki/../gleboki/a.txt/../../../katalog/gleboki/a.txt/bardzo/dlugi/cel/dowiazania"

run -t 5 -- obraz2.img /a/plik
check_out_str "obraz2.img: bloki 4 KiB, i-wezly po 256 B (s_inode_size)" "drugi obraz"

run -t 5 -- obraz.img /katalog/usuniety
check_code_nonzero "skasowany plik /katalog/usuniety: nie ma go"
run -t 5 -- obraz.img /nie_ma_takiego
check_code_nonzero "nieistniejąca ścieżka: błąd"
run -t 5 -- obraz.img /README.txt/cos
check_code_nonzero "plik w roli katalogu: błąd"
run -t 5 -- obraz.img /katalog/plik
check_code_nonzero "przedrostek nazwy (plik zamiast plik.txt): błąd"

summary
