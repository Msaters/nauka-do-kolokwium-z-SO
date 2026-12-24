#!/usr/bin/env bash
# Wspolna biblioteka testow. Uzycie w testy/test.sh:
#   source "$(dirname "$0")/../../../common/test_lib.sh"
#   init "$1"
#   ... testy ...
#   summary
#
# Wszystkie testy sprawdzaja tylko stdout i kod wyjscia.
# stderr jest zapisywany do $WORK/err i pokazywany przy bledzie (mozesz tam debugowac).

set -u

_PASS=0
_FAIL=0
_TASKDIR=""
PROG=""
WORK=""
OUT=""
ERR=""
CODE=0

if [ -t 1 ]; then
  _G=$'\e[32m'; _R=$'\e[31m'; _Y=$'\e[33m'; _N=$'\e[0m'
else
  _G=""; _R=""; _Y=""; _N=""
fi

# init <sciezka do programu>
init() {
  if [ $# -lt 1 ] || [ ! -x "$1" ]; then
    echo "${_R}Brak skompilowanego programu do testowania: ${1:-?}${_N}"
    exit 2
  fi
  PROG="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
  _TASKDIR="$(cd "$(dirname "${BASH_SOURCE[1]}")/.." && pwd)"
  WORK="$(mktemp -d "${TMPDIR:-/tmp}/so-test.XXXXXX")"
  OUT="$WORK/.out"
  ERR="$WORK/.err"
  trap '_cleanup' EXIT
  cd "$WORK" || exit 2
  if [ "$(basename "$PROG")" = rozwiazanie ]; then _KTO="rozwiązanie wzorcowe"; else _KTO="Twoje rozwiązanie"; fi
  echo "== $(basename "$_TASKDIR"): $_KTO"
}

_cleanup() {
  # zabij wszystko, co zostalo po programie w naszej grupie procesow
  jobs -p | xargs -r kill -9 2>/dev/null
  cd / || return
  case "$(basename "$WORK")" in so-test.??????) rm -rf -- "$WORK" ;; esac
}

# Kopiuje pliki z katalogu pliki/ zadania do katalogu roboczego.
copy_files() {
  if [ -d "$_TASKDIR/pliki" ]; then
    cp -r "$_TASKDIR/pliki/." "$WORK/"
  fi
}

# Sciezka do pliku z katalogu testy/ zadania.
tfile() { echo "$_TASKDIR/testy/$1"; }

# run [-i plik_wejscia] [-t sekundy] -- argumenty...
# Uruchamia program, wynik w $OUT, $ERR, $CODE. Domyslnie stdin=/dev/null, limit 5 s.
run() {
  local input=/dev/null tmo=5
  while [ $# -gt 0 ]; do
    case "$1" in
      -i) input="$2"; shift 2 ;;
      -t) tmo="$2"; shift 2 ;;
      --) shift; break ;;
      *) break ;;
    esac
  done
  local t0 t1
  _LAST_ARGS="$*"; _LAST_BG=0; _RAN=1; _RUN_ID=$((_RUN_ID + 1))
  cat "$input" > "$WORK/.last_in" 2>/dev/null
  t0=$(date +%s%N)
  { timeout -k 1 "$tmo" "$PROG" "$@" < "$input" > "$OUT" 2> "$ERR"; } 2>/dev/null
  CODE=$?
  t1=$(date +%s%N)
  TIMED_OUT=0
  if [ "$CODE" -eq 124 ] || { [ "$CODE" -eq 137 ] && [ $(( (t1 - t0) / 1000000 )) -ge $((tmo * 1000)) ]; }; then
    TIMED_OUT=1
  fi
}
TIMED_OUT=0
_LAST_ARGS=""
_LAST_BG=0
_RAN=0
_RUN_ID=0
_SHOWN_RUN=-1
_SHOWN_IN=0

# run_pipe [-t sekundy] -- argumenty...
# Jak run, ale stdout programu prowadzi do rury (a nie do pliku).
run_pipe() {
  local tmo=5
  if [ "${1:-}" = "-t" ]; then tmo="$2"; shift 2; fi
  [ "${1:-}" = "--" ] && shift
  _LAST_ARGS="$*"; _LAST_BG=0; _RAN=1; _RUN_ID=$((_RUN_ID + 1)); : > "$WORK/.last_in"
  timeout -k 1 "$tmo" "$PROG" "$@" < /dev/null 2> "$ERR" | cat > "$OUT"
  CODE=${PIPESTATUS[0]}
  TIMED_OUT=0; [ "$CODE" -eq 124 ] && TIMED_OUT=1
}

pass() { _PASS=$((_PASS + 1)); echo "  ${_G}✓${_N} $1"; }

# _widoczne: zamienia niewidoczne znaki na czytelne (\0, \t, \r)
_SED_WIDOCZNE='s/\x00/\\0/g; s/\t/\\t/g; s/\r/\\r/g'
for _c in 01 02 03 04 05 06 07 08 0b 0c 0e 0f 10 11 12 13 14 15 16 17 18 19 1a 1b 1c 1d 1e 1f 7f; do
  _SED_WIDOCZNE="$_SED_WIDOCZNE; s/\\x$_c/\\\\x$_c/g"
done
_widoczne() { LC_ALL=C sed "$_SED_WIDOCZNE" "$@"; }

# _pokaz_dane <plik> <naglowek 12 znakow>: dane wejsciowe, najwyzej 8 linii po 70 znakow
_pokaz_dane() {
  local f="$1" n
  n=$(wc -l < "$f")
  [ -n "$(tail -c1 "$f")" ] && n=$((n + 1))
  _widoczne "$f" | head -n 8 | LC_ALL=C awk -v h="$2" '{
      t = $0
      if (t == "") t = "(pusta linia)"
      else if (length(t) > 70) t = substr(t, 1, 60) "… (razem " length($0) " znaków)"
      printf "      %s %s\n", (NR == 1 ? h : "            "), t }'
  [ "$n" -gt 8 ] && echo "                   … (razem $n linii)"
  [ -n "$(tail -c1 "$f")" ] && echo "                   (ostatnia linia bez \\n na końcu)"
  return 0
}

# _opis_uruchomienia: jak test uruchomił program (argumenty i stdin)
_opis_uruchomienia() {
  [ "$_RAN" -eq 1 ] || return 0
  local f="$WORK/.last_in" rozmiar
  rozmiar=$(stat -c %s "$f" 2>/dev/null || echo 0)
  if [ "$_SHOWN_RUN" -eq "$_RUN_ID" ]; then
    echo "      Uruchomienie: to samo co w teście wyżej."
    if [ "$rozmiar" -gt "$_SHOWN_IN" ]; then
      tail -c +$((_SHOWN_IN + 1)) "$f" > "$WORK/.nowe_in"
      _pokaz_dane "$WORK/.nowe_in" "Dosłano:    "
    fi
    _SHOWN_IN=$rozmiar
    return 0
  fi
  _SHOWN_RUN=$_RUN_ID; _SHOWN_IN=$rozmiar
  echo "      Uruchomiono: ./zadanie${_LAST_ARGS:+ $_LAST_ARGS}"
  local naglowek="Na stdin:   "
  [ "$_LAST_BG" -eq 1 ] && naglowek="Wysłano:    "
  [ -s "$f" ] && _pokaz_dane "$f" "$naglowek"
  return 0
}

fail() {
  _FAIL=$((_FAIL + 1))
  echo "  ${_R}✗ $1${_N}"
  shift
  _opis_uruchomienia
  local line
  for line in "$@"; do echo "      $line"; done
  if [ -s "$ERR" ]; then
    local n first
    n=$(wc -l < "$ERR")
    if [ -n "${V:-}" ]; then
      echo "      ${_Y}stderr (nie jest sprawdzany):${_N}"
      _widoczne "$ERR" | head -n 20 | sed 's/^/        /'
    else
      first=$(_widoczne "$ERR" | head -n 1 | cut -c1-50)
      echo "      ${_Y}stderr (nie jest sprawdzany):${_N} „${first}”$( [ "$n" -gt 1 ] && echo " i jeszcze $((n - 1)) linii") (całość: make test V=1)"
    fi
  fi
}

# _koniec_programu: opis nietypowego zakończenia (sygnał, limit czasu) albo nic
_koniec_programu() {
  if [ "${TIMED_OUT:-0}" -eq 1 ]; then
    echo "program nie skończył się w limicie czasu i został zabity"
  elif [ "$CODE" -gt 128 ] && [ "$CODE" -lt 160 ]; then
    echo "program został zabity sygnałem $((CODE - 128)) (SIG$(kill -l $((CODE - 128)) 2>/dev/null))"
  fi
}

# _tabela <oczekiwany plik> <faktyczny plik> <podpis faktycznego>
# Porównanie linia po linii: zgodne linie bez znaczka, różne oznaczone ✗.
_tabela() {
  _widoczne "$1" > "$WORK/.ta"; _widoczne "$2" > "$WORK/.tb"
  awk -v kol="$3" -v R="$_R" -v N="$_N" '
    function skroc(t) { return length(t) > 32 ? substr(t, 1, 29) "..." : t }
    function pokaz(t, jest) { if (!jest) return "(brak linii)"; if (t == "") return "(pusta linia)"; return skroc(t) }
    FILENAME == ARGV[1] { a[++na] = $0; next }
    { b[++nb] = $0 }
    END {
      n = na > nb ? na : nb
      for (i = 1; i <= n; i++) if (!(i in a) || !(i in b) || a[i] != b[i]) roz[i] = 1
      printf "        %5s  %-34s %s\n", "linia", "oczekiwano", kol
      grup = 0; ost = 0
      for (i = 1; i <= n; i++) {
        blisko = (i in roz) || ((i - 1) in roz) || ((i + 1) in roz)
        if (n > 12 && !blisko) continue
        if (n > 12 && (i in roz) && !((i - 1) in roz)) { grup++; if (grup > 3) { printf "        … dalej są jeszcze inne różnice\n"; break } }
        if (ost && i > ost + 1) printf "        …\n"
        ost = i
        ja = (i in a); jb = (i in b)
        ta = ja ? pokaz(a[i], 1) : pokaz("", 0); tb = jb ? pokaz(b[i], 1) : pokaz("", 0)
        if (i in roz) printf "      %s✗ %5d  %-34s %s%s\n", R, i, ta, tb, N
        else          printf "        %5d  %-34s %s\n", i, ta, tb
      }
    }' "$WORK/.ta" "$WORK/.tb"
}

# _koniec_linii <oczekiwany> <faktyczny>: uwaga o brakującym/zbędnym \n na końcu
_koniec_linii() {
  local ea eb
  ea=$(tail -c1 "$1" | od -An -c | tr -d ' '); eb=$(tail -c1 "$2" | od -An -c | tr -d ' ')
  if [ "$ea" = '\n' ] && [ -s "$2" ] && [ "$eb" != '\n' ]; then echo "ostatnia linia nie kończy się znakiem nowej linii (\\n)"; fi
  if [ "$ea" != '\n' ] && [ -s "$1" ] && [ "$eb" = '\n' ]; then echo "na końcu jest zbędny znak nowej linii (\\n)"; fi
}

# check_out <nazwa> <plik z oczekiwanym wyjsciem>
check_out() {
  local name="$1" exp="$2" k
  k=$(_koniec_programu)
  if [ "$TIMED_OUT" -eq 1 ]; then
    fail "$name" "$k"
  elif cmp -s "$exp" "$OUT"; then
    pass "$name"
  else
    local d
    mapfile -t d < <(_tabela "$exp" "$OUT" "Twój program"; _koniec_linii "$exp" "$OUT" | sed 's/^/  Uwaga: /')
    if [ -n "$k" ]; then fail "$name" "Uwaga: $k" "stdout różni się od oczekiwanego:" "${d[@]}"
    else fail "$name" "stdout różni się od oczekiwanego:" "${d[@]}"; fi
  fi
}

# check_out_str <nazwa> <oczekiwany tekst> (bez koncowego \n -- dodawany automatycznie, jesli niepusty)
check_out_str() {
  local name="$1" exp="$WORK/.exp"
  if [ -n "$2" ]; then printf '%s\n' "$2" > "$exp"; else : > "$exp"; fi
  check_out "$name" "$exp"
}

# check_code <nazwa> <oczekiwany kod>
check_code() {
  if [ "$CODE" -eq "$2" ]; then
    pass "$1"
  else
    local k; k=$(_koniec_programu)
    fail "$1" "kod wyjścia: oczekiwano $2, jest $CODE${k:+ ($k)}"
  fi
}

# check_code_nonzero <nazwa>
check_code_nonzero() {
  if [ "$CODE" -ne 0 ] && [ "$TIMED_OUT" -eq 0 ]; then
    pass "$1"
  else
    local k; k=$(_koniec_programu)
    fail "$1" "oczekiwano kodu wyjścia różnego od 0 (błąd), jest $CODE${k:+ ($k)}"
  fi
}

# check_file <nazwa> <oczekiwany plik> <faktyczny plik>
check_file() {
  if cmp -s "$2" "$3"; then pass "$1"; return; fi
  if [ ! -e "$3" ]; then fail "$1" "plik $3 nie istnieje"; return; fi
  local d
  mapfile -t d < <(_tabela "$2" "$3" "w pliku")
  fail "$1" "zawartość pliku $3 różni się od oczekiwanej (rozmiar: oczekiwano $(stat -c %s "$2") B, jest $(stat -c %s "$3") B):" "${d[@]}"
}

# --- program w tle, sterowany przez test ---
# bg_start [argumenty]  -- uruchamia program w tle; jego stdin to FIFO, do ktorego test pisze przez feed.
# feed <tekst>          -- dopisuje tekst (z interpretacja \n jak w printf %b) na stdin programu.
# bg_close              -- zamyka stdin programu (program dostaje EOF).
# bg_wait [sekundy]     -- czeka na koniec programu (domyslnie 5 s), ustawia $CODE (124 = limit czasu).
BG_PID=""
bg_start() {
  local fifo="$WORK/.in"
  [ -p "$fifo" ] || mkfifo "$fifo"
  _LAST_ARGS="$*"; _LAST_BG=1; _RAN=1; _RUN_ID=$((_RUN_ID + 1)); : > "$WORK/.last_in"
  "$PROG" "$@" < "$fifo" > "$OUT" 2> "$ERR" &
  BG_PID=$!
  exec 7> "$fifo"
}
feed() { printf '%b' "$1" >> "$WORK/.last_in"; ( trap '' PIPE; printf '%b' "$1" >&7 ) 2>/dev/null; }
bg_close() { exec 7>&-; }
bg_wait() {
  local tmo="${1:-5}" i=0
  while kill -0 "$BG_PID" 2>/dev/null && [ $i -lt $((tmo * 20)) ]; do
    sleep 0.05; i=$((i + 1))
  done
  if kill -0 "$BG_PID" 2>/dev/null; then
    kill -9 "$BG_PID" 2>/dev/null; wait "$BG_PID" 2>/dev/null; CODE=124; TIMED_OUT=1
  else
    wait "$BG_PID"; CODE=$?; TIMED_OUT=0
  fi
}

# expect_now <nazwa> <oczekiwany tekst>
# Czeka do 1 s, az stdout programu bedzie rowny oczekiwanemu (bez czekania na koniec programu).
# Wykrywa buforowanie stdout: wynik musi pojawic sie od razu po zdarzeniu.
expect_now() {
  local exp="$WORK/.exp"
  if [ -n "$2" ]; then printf '%s\n' "$2" > "$exp"; else : > "$exp"; fi
  expect_now_file "$1" "$exp"
}

# expect_now_raw <nazwa> <tekst w formacie printf %b> -- jak expect_now, ale bez dopisywania \n
expect_now_raw() {
  printf '%b' "$2" > "$WORK/.exp"
  expect_now_file "$1" "$WORK/.exp"
}

# expect_now_file <nazwa> <plik z oczekiwanym wyjsciem>
expect_now_file() {
  local name="$1" exp="$2" i
  for i in $(seq 20); do
    cmp -s "$exp" "$OUT" && { pass "$name"; return; }
    sleep 0.05
  done
  local d
  mapfile -t d < <(_tabela "$exp" "$OUT" "jest po 1 s"; _koniec_linii "$exp" "$OUT" | sed 's/^/  Uwaga: /')
  if [ ! -s "$OUT" ] || cmp -s "$OUT" <(head -c "$(stat -c %s "$OUT")" "$exp"); then
    if [ -n "$BG_PID" ] && ! kill -0 "$BG_PID" 2>/dev/null; then
      fail "$name" "odpowiedź nie pojawiła się na stdout, a program już się zakończył:" "${d[@]}"
    else
      fail "$name" "odpowiedź nie pojawiła się na stdout w ciągu 1 s, a program nadal działa:" "${d[@]}"
    fi
  else
    fail "$name" "stdout różni się od oczekiwanego:" "${d[@]}"
  fi
}

# still_raw <nazwa> <tekst w formacie printf %b> -- przez 0,4 s stdout ma pozostac dokladnie taki
still_raw() {
  sleep 0.4
  printf '%b' "$2" > "$WORK/.exp"
  if cmp -s "$WORK/.exp" "$OUT"; then pass "$1"; return; fi
  local d
  mapfile -t d < <(_tabela "$WORK/.exp" "$OUT" "jest po 0,4 s"; _koniec_linii "$WORK/.exp" "$OUT" | sed 's/^/  Uwaga: /')
  fail "$1" "stdout różni się od oczekiwanego:" "${d[@]}"
}

# _pierwsza_roznica <oczekiwany> <faktyczny>: gdzie zaczyna sie roznica (bajty od 1)
_pierwsza_roznica() {
  local r sa sb
  r=$(LC_ALL=C cmp "$1" "$2" 2>&1 | grep -o 'differ: \(byte\|char\) [0-9]*' | grep -o '[0-9]*$')
  if [ -n "$r" ]; then echo "pierwsza różnica w bajcie $r"; return; fi
  sa=$(stat -c %s "$1"); sb=$(stat -c %s "$2")
  if [ "$sb" -lt "$sa" ]; then echo "początek się zgadza, ale brakuje końca (od bajtu $((sb + 1)))"
  elif [ "$sa" -eq 0 ]; then echo "oczekiwano pustego wyniku"
  elif [ "$sb" -gt "$sa" ]; then echo "początek się zgadza, ale po bajcie $sa są jeszcze dane"; fi
}

# _linie <plik> [ile]: linie pliku do komunikatu (widoczne znaki, najwyzej 12 albo [ile])
_linie() {
  if [ ! -s "$1" ]; then echo "  (nic)"; return; fi
  _widoczne "$1" | head -n "${2:-12}" | LC_ALL=C awk '{ t = length($0) > 60 ? substr($0, 1, 57) "..." : $0; printf "  %s\n", (t == "" ? "(pusta linia)" : t) }'
  local n; n=$(wc -l < "$1")
  [ "$n" -gt "${2:-12}" ] && echo "  … (razem $n linii)"
  return 0
}

# _linia <plik> <numer|$>: dana linia w cudzyslowie albo (brak linii)
_linia() {
  local n
  n=$(awk 'END { print NR }' "$1" 2>/dev/null)
  if [ "$2" = '$' ]; then [ "${n:-0}" -gt 0 ] && _cytat "$(tail -n 1 "$1")" || printf '(brak linii)'
  elif [ "${n:-0}" -ge "$2" ]; then _cytat "$(sed -n "$2p" "$1")"
  else printf '(brak linii)'; fi
}

# _cytat <tekst>: tekst w cudzyslowie, z widocznymi znakami niedrukowalnymi
_cytat() { printf '„%s”' "$(printf '%s' "$1" | _widoczne)"; }

# --- narzedzia do testow procesow ---

# cpu_ticks <pid>  -> utime+stime w tickach zegara (z /proc/pid/stat)
cpu_ticks() {
  awk '{print $14 + $15}' "/proc/$1/stat" 2>/dev/null || echo 0
}

# zombie_children <pid> -> liczba dzieci w stanie Z
zombie_children() {
  local c n=0
  for c in $(cat /proc/"$1"/task/*/children 2>/dev/null); do
    if [ "$(awk '{print $3}' /proc/"$c"/stat 2>/dev/null)" = "Z" ]; then n=$((n + 1)); fi
  done
  echo "$n"
}

# open_fds <pid> -> lista otwartych deskryptorow
open_fds() { ls /proc/"$1"/fd 2>/dev/null | sort -n | tr '\n' ' '; }

# wakeups <pid> -> liczba przelaczen kontekstu (ile razy proces byl wybudzany)
wakeups() {
  awk '/ctxt_switches/ {s += $2} END {print s + 0}' "/proc/$1/status" 2>/dev/null || echo 0
}

# check_idle <nazwa> <pid> [max wybudzen, domyslnie 5] -- przez 1 s bezczynnosci proces nie moze zuzywac CPU
# ani byc wybudzany (poll z krotkim limitem czasu tez jest aktywnym czekaniem)
check_idle() {
  local c0 c1 w0 w1 maxw="${3:-5}"
  c0=$(cpu_ticks "$2"); w0=$(wakeups "$2")
  sleep 1
  c1=$(cpu_ticks "$2"); w1=$(wakeups "$2")
  if [ $((c1 - c0)) -le 3 ] && [ $((w1 - w0)) -le "$maxw" ]; then
    pass "$1 (w 1 s: $((c1 - c0)) tików CPU, $((w1 - w0)) wybudzeń)"
  else
    fail "$1" "w 1 s bezczynności: $((c1 - c0)) tików CPU, $((w1 - w0)) wybudzeń (dopuszczalne: do 3 tików i do $maxw wybudzeń)"
  fi
}

# check_banned <nazwa> <funkcja...> -- program nie moze wolac podanych funkcji z biblioteki
# (nm -D na skompilowanym programie, jak w 10.3; widzi tylko bezposrednie wywolania).
# Lapie tez warianty, na ktore kompilator zamienia wywolania: __isoc99_scanf, __fgets_chk, getc_unlocked...
check_banned() {
  local name="$1" re used _RAN=0 ERR=/dev/null; shift  # fail nie pokazuje wtedy ostatniego uruchomienia
  if ! command -v nm > /dev/null; then echo "   (pominięto test „$name”: brak programu nm)"; return; fi
  re=$(IFS='|'; echo "$*")
  used=$(nm -D "$PROG" 2>/dev/null | awk '$1 == "U" { sub(/@.*/, "", $2); print $2 }' \
    | grep -xE "(__isoc99_|__isoc23_|_IO_|__)?($re)(_chk|_unlocked)?" | sort -u | tr '\n' ' ')
  if [ -n "$used" ]; then fail "$name" "w programie są wywołania: ${used% }"
  else pass "$name"; fi
}

# check_forks_before_wait [-r] <nazwa> <N> <argumenty...> -- uruchamia program pod strace -f i sprawdza,
# ze rodzic utworzyl N dzieci, zanim pierwszy raz zaczal na nie czekac (wait4/waitid), a z -r takze
# zanim pierwszy raz czytal z rury. Bez strace (albo gdy strace nie moze sledzic procesow) test jest pomijany.
check_forks_before_wait() {
  local rury=0 name n res f fw co; [ "$1" = -r ] && { rury=1; shift; }
  name="$1" n="$2"; shift 2
  if ! command -v strace > /dev/null; then echo "   (pominięto test „$name”: brak programu strace)"; return; fi
  rm -f "$WORK/.trace"
  _LAST_ARGS="$* (pod strace -f)"; _LAST_BG=0; _RAN=1; _RUN_ID=$((_RUN_ID + 1)); : > "$WORK/.last_in"
  timeout 10 strace -f -qq -e trace=fork,vfork,clone,clone3,wait4,waitid,pipe,pipe2,read,close \
    -o "$WORK/.trace" "$PROG" "$@" < /dev/null > "$OUT" 2> "$ERR"
  if [ ! -s "$WORK/.trace" ]; then echo "   (pominięto test „$name”: strace nie mógł śledzić programu)"; return; fi
  res=$(awk -v rury="$rury" 'function fd(x, pre) { sub(pre, "", x); sub(/[^0-9].*/, "", x); return x }
    function zdarzenie(opis) { if (!done) { done = 1; fw = f; co = opis } }
    NR == 1 { p = $1 }
    $1 != p || $2 ~ /^<\.\.\./ { next }
    $2 ~ /^(fork|vfork|clone|clone3)\(/ { f++; next }
    $2 ~ /^(wait4|waitid)\(/ { zdarzenie("czekać na dziecko"); next }
    $2 ~ /^pipe2?\(\[/ { r[fd($2, "^pipe2?\\(\\[")] = 1; next }
    $2 ~ /^close\(/ { delete r[fd($2, "^close\\(")]; next }
    rury && $2 ~ /^read\(/ && (fd($2, "^read\\(") in r) { zdarzenie("czytać z rury") }
    END { if (!done) fw = f; print f + 0, fw + 0, co }' "$WORK/.trace")
  read -r f fw co <<< "$res"
  if [ "$fw" -ge "$n" ]; then pass "$name"
  elif [ "$f" -lt "$n" ]; then fail "$name" "rodzic utworzył $f procesów potomnych, oczekiwano $n"
  else fail "$name" "rodzic zaczął $co, gdy utworzył dopiero $fw z $n dzieci"; fi
}

# fifo_write <fifo> <tekst> -- jak `printf '%b' tekst > fifo`, ale z limitem 2 s
# (gdy program nie otworzyl kolejki, otwarcie do zapisu by sie zawiesilo)
fifo_write() {
  timeout 2 bash -c 'printf "%b" "$2" > "$1"' _ "$1" "$2" 2>/dev/null
}

# check_no_leftovers <nazwa> -- po zakonczeniu programu nie moze dzialac zaden jego proces (czeka do 1 s)
check_no_leftovers() {
  local i left
  for i in $(seq 20); do
    left=$(pgrep -f -- "^$PROG( |$)" | wc -l)
    [ "$left" -eq 0 ] && { pass "$1"; return; }
    sleep 0.05
  done
  fail "$1" "nadal działa $left proces(ów) programu:" "$(pgrep -af -- "^$PROG( |$)" | head -3)"
  pkill -9 -f -- "^$PROG( |$)"
}

summary() {
  local razem=$((_PASS + _FAIL))
  if [ "$_FAIL" -eq 0 ]; then echo "   ${_G}Wynik: wszystkie testy zaliczone ($razem/$razem).${_N}"
  else echo "   Wynik: zaliczone $_PASS z $razem testów."; fi
  [ "$_FAIL" -eq 0 ]
}
