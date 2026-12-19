#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

# oczekiwany wynik z wbudowanego testu powloki ([ -r ] itd.: to samo, co mowi jadro)
expected() { # expected <tryb> <plik...>
  local m="$1" f ok; shift
  for f in "$@"; do
    if [ ! -e "$f" ] && [ ! -L "$f" ]; then echo "$f: brak"; continue; fi
    ok=tak
    case "$m" in *r*) [ -r "$f" ] || ok=nie ;; esac
    case "$m" in *w*) [ -w "$f" ] || ok=nie ;; esac
    case "$m" in *x*) [ -x "$f" ] || ok=nie ;; esac
    echo "$f: $ok"
  done
}

if command -v nm >/dev/null && nm -D "$PROG" 2>/dev/null | grep -qE ' U (access|faccessat|faccessat2|euidaccess|eaccess)(@|$)'; then
  fail "program nie uzywa access/faccessat/euidaccess" "w programie jest wywolanie funkcji z rodziny access"
else
  pass "program nie uzywa access/faccessat/euidaccess"
fi

for m in 000 400 200 100 600 700 070 007 077 750 644 711 4755; do : > "m$m"; chmod "$m" "m$m"; done
mkdir kat; chmod 700 kat
mkdir kat_bez_x; chmod 600 kat_bez_x
mine="m000 m400 m200 m100 m600 m700 m070 m007 m077 m750 m644 m711 m4755 kat kat_bez_x"

for m in r w x rw rx rwx; do
  run -t 3 -- "$m" $mine
  expected "$m" $mine > exp
  check_out "moje pliki, tryb $m (wlasciciel: tylko bity wlasciciela)" exp
done

sysf=""
for f in /etc/passwd /etc/shadow /etc/sudoers /usr/bin/passwd /root /bin/sh /etc/hostname; do
  [ -e "$f" ] && sysf="$sysf $f"
done
# pliki obcych wlascicieli z grupa, do ktorej naleze (grupy dodatkowe)
mygroups=" $(id -G) "
grp=0
for f in /dev/* /etc/* /var/*; do
  [ -e "$f" ] || continue
  [ "$(stat -c %u -- "$f")" = "$(id -u)" ] && continue
  case "$mygroups" in *" $(stat -c %g -- "$f") "*) sysf="$sysf $f"; grp=$((grp + 1)) ;; esac
  [ "$grp" -ge 5 ] && break
done
for m in r w x rw; do
  run -t 3 -- "$m" $sysf nie_ma_takiego_pliku
  expected "$m" $sysf nie_ma_takiego_pliku > exp
  check_out "pliki systemowe ($grp z moja grupa dodatkowa), tryb $m" exp
done
echo "   (uruchomiono jako $(id -un), uid $(id -u); jako root wyniki sa inne niz dla zwyklego uzytkownika)"
summary
