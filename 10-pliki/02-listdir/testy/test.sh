#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

# oczekiwana linia dla pliku $1/$2 (z coreutils stat)
expect_line() {
  local f="$1/$2" a h u g
  read -r a h u g < <(stat -c '%A %h %U %G' -- "$f")
  case "$a" in
    c*|b*) printf '%s %s %s %s %d, %d %s\n' "$a" "$h" "$u" "$g" \
             "0x$(stat -c %t -- "$f")" "0x$(stat -c %T -- "$f")" "$2" ;;
    l*)    printf '%s %s %s %s %s %s -> %s\n' "$a" "$h" "$u" "$g" "$(stat -c %s -- "$f")" "$2" "$(readlink -- "$f")" ;;
    *)     printf '%s %s %s %s %s %s\n' "$a" "$h" "$u" "$g" "$(stat -c %s -- "$f")" "$2" ;;
  esac
}

mkdir d && cd d || exit 2
printf 'ala ma kota\n' > plik.txt; chmod 644 plik.txt
printf '#!/bin/sh\necho hej\n' > skrypt.sh; chmod 755 skrypt.sh
: > suid; chmod 4755 suid
: > suid_bez_x; chmod 4644 suid_bez_x
: > sgid_plik; chmod 2755 sgid_plik
mkdir sgid_kat; chmod 2775 sgid_kat
mkdir sticky; chmod 1777 sticky
mkdir sticky_bez_x; chmod 1776 sticky_bez_x
mkdir pusty_kat; chmod 700 pusty_kat
: > nic; chmod 000 nic
ln -s plik.txt link
ln -s /nie/ma/takiego/pliku zerwany
ln plik.txt twardy
mkfifo kolejka; chmod 640 kolejka
head -c 123456 /dev/zero > duzy; chmod 600 duzy
printf 'x' > .ukryty
cd ..

run -t 5 -- d
for f in d/*; do
  n=$(basename "$f")
  exp=$(expect_line d "$n")
  if grep -qxF -- "$exp" "$OUT"; then pass "$exp"
  else fail "$exp" "brak takiej linii; dla tego pliku jest: '$(grep -E " $n( |\$)" "$OUT" | head -1)'"; fi
done
n_exp=$(ls d | wc -l); n_out=$(wc -l < "$OUT")
if [ "$n_out" -eq "$n_exp" ]; then pass "liczba linii: $n_exp (kazdy plik raz)"
else fail "liczba linii: $n_exp (kazdy plik raz)" "jest $n_out linii"; fi
for f in d/*; do expect_line d "$(basename "$f")"; done | sort > exp1
check_code "kod 0" 0
grep -q 'ukryty' "$OUT" && fail "pliki zaczynajace sie od kropki pominiete" "jest .ukryty" || pass "pliki zaczynajace sie od kropki pominiete"

devs=""
for n in null zero full random urandom tty; do [ -e "/dev/$n" ] && devs="$devs $n"; done
for n in $devs; do expect_line /dev "$n"; done | sort > exp2
run -t 5 -- /dev
for n in $devs; do grep -E " $n\$" "$OUT"; done | sort > out2
if cmp -s exp2 out2; then pass "urzadzenia znakowe w /dev: major, minor zamiast rozmiaru ($(echo $devs))"
else
  mapfile -t df < <(diff -u --label oczekiwane --label twoje exp2 out2 | sed -n '3,12p')
  fail "urzadzenia znakowe w /dev: major, minor zamiast rozmiaru" "${df[@]}"
fi

cd d
run -t 5 --
sort "$OUT" > ../out3
cd ..
if cmp -s exp1 out3; then pass "bez argumentu: biezacy katalog"
else fail "bez argumentu: biezacy katalog" "wynik inny niz dla ./zadanie d"; fi

run -t 5 -- nie_ma_takiego_katalogu
check_code_nonzero "nieistniejacy katalog: blad"
chmod 700 d/pusty_kat

summary
