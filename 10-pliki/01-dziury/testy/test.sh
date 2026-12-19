#!/usr/bin/env bash
source "$(dirname "$0")/../../../common/test_lib.sh"
init "$1"

# expected_file <plik> <N> <K...> -- buduje oczekiwana zawartosc (dziury = zera)
expected_file() {
  local f="$1" n="$2"; shift 2
  head -c $((n * 4096)) /dev/zero > "$f"
  local k c
  for k in "$@"; do
    c=$(printf "\\$(printf '%03o' $((65 + k % 26)))")
    head -c 4096 /dev/zero | tr '\0' "$c" | dd of="$f" bs=4096 seek="$k" conv=notrunc status=none
  done
}

# probe: czy system plikow w ogole robi dziury (np. tmpfs, ext4 tak)
truncate -s 1M .probe 2>/dev/null
HOLES=0; [ "$(stat -c %b .probe 2>/dev/null)" = "0" ] && HOLES=1

check_case() { # check_case <opis> <N> <K...>
  local opis="$1"; shift
  local n="$1"
  run -t 5 -- plik.bin "$@"
  expected_file exp.bin "$@"
  check_code "$opis: kod 0" 0
  check_file "$opis: zawartosc (dane w blokach, zera w dziurach)" exp.bin plik.bin
  local size blocks
  size=$(stat -c %s plik.bin); blocks=$(stat -c %b plik.bin)
  check_out_str "$opis: wypisany rozmiar i st_blocks*512" "rozmiar: $size B, zajete: $((blocks * 512)) B"
  if [ "$HOLES" -eq 1 ]; then
    local nk=$(( $# - 1 ))
    if [ $((blocks * 512)) -le $(( (nk + 2) * 4096 )) ]; then
      pass "$opis: plik jest rzadki ($((blocks * 512)) B na dysku zamiast $size)"
    else
      fail "$opis: plik jest rzadki" "zajete $((blocks * 512)) B przy $nk blokach danych (zapisujesz zera zamiast robic dziury?)"
    fi
  fi
}

check_case "4 bloki, dane w 0 i 2" 4 0 2
check_case "100 blokow, dane w 50 (dziura na koncu)" 100 50
check_case "256 blokow, dane w 0 i 255" 256 0 255
check_case "10 blokow, same dziury" 10
check_case "3 bloki, wszystkie z danymi" 3 2 0 1

printf 'stara zawartosc, dluga ' > plik.bin; head -c 100000 /dev/urandom >> plik.bin
run -t 5 -- plik.bin 2 1
expected_file exp.bin 2 1
check_file "istniejacy plik jest najpierw czyszczony (O_TRUNC)" exp.bin plik.bin

summary
