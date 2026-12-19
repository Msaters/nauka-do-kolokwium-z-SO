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
    echo "${_R}Brak programu do testowania: ${1:-?} (czy kompilacja sie udala?)${_N}"
    exit 2
  fi
  PROG="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
  _TASKDIR="$(cd "$(dirname "${BASH_SOURCE[1]}")/.." && pwd)"
  WORK="$(mktemp -d "${TMPDIR:-/tmp}/so-test.XXXXXX")"
  OUT="$WORK/.out"
  ERR="$WORK/.err"
  trap '_cleanup' EXIT
  cd "$WORK" || exit 2
  echo "== $(basename "$_TASKDIR") ($(basename "$PROG"))"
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

# run_pipe [-t sekundy] -- argumenty...
# Jak run, ale stdout programu prowadzi do rury (a nie do pliku).
run_pipe() {
  local tmo=5
  if [ "${1:-}" = "-t" ]; then tmo="$2"; shift 2; fi
  [ "${1:-}" = "--" ] && shift
  timeout -k 1 "$tmo" "$PROG" "$@" < /dev/null 2> "$ERR" | cat > "$OUT"
  CODE=${PIPESTATUS[0]}
  TIMED_OUT=0; [ "$CODE" -eq 124 ] && TIMED_OUT=1
}

pass() { _PASS=$((_PASS + 1)); echo "  ${_G}[OK]${_N}   $1"; }

fail() {
  _FAIL=$((_FAIL + 1))
  echo "  ${_R}[FAIL]${_N} $1"
  shift
  local line
  for line in "$@"; do echo "         $line"; done
  if [ -s "$ERR" ]; then
    echo "         ${_Y}stderr programu (pierwsze 5 linii):${_N}"
    head -n 5 "$ERR" | sed 's/^/           /'
  fi
}

# check_out <nazwa> <plik z oczekiwanym wyjsciem>
check_out() {
  local name="$1" exp="$2"
  if [ "$TIMED_OUT" -eq 1 ]; then
    fail "$name" "przekroczono limit czasu (program sie zawiesil?)"
  elif cmp -s "$exp" "$OUT"; then
    pass "$name"
  else
    local d
    mapfile -t d < <(diff -a -u --label oczekiwane --label twoje "$exp" "$OUT" | sed -n '3,15p' | cat -A | sed 's/\$$//; s/^/  /')
    fail "$name" "stdout rozni sie od oczekiwanego (- oczekiwane, + Twoje; ^@ to bajt zerowy):" "${d[@]}"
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
    fail "$1" "kod wyjscia: oczekiwano $2, jest $CODE"
  fi
}

# check_code_nonzero <nazwa>
check_code_nonzero() {
  if [ "$CODE" -ne 0 ] && [ "$TIMED_OUT" -eq 0 ]; then
    pass "$1"
  else
    fail "$1" "oczekiwano niezerowego kodu wyjscia (bledu), jest $CODE"
  fi
}

# check_file <nazwa> <oczekiwany plik> <faktyczny plik>
check_file() {
  if cmp -s "$2" "$3"; then pass "$1"; else fail "$1" "plik $3 rozni sie od oczekiwanego"; fi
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
  "$PROG" "$@" < "$fifo" > "$OUT" 2> "$ERR" &
  BG_PID=$!
  exec 7> "$fifo"
}
feed() { ( trap '' PIPE; printf '%b' "$1" >&7 ) 2>/dev/null; }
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
  local name="$1" exp="$WORK/.exp" i
  if [ -n "$2" ]; then printf '%s\n' "$2" > "$exp"; else : > "$exp"; fi
  for i in $(seq 20); do
    cmp -s "$exp" "$OUT" && { pass "$name"; return; }
    sleep 0.05
  done
  fail "$name" "po 1 s stdout nadal nie jest taki jak oczekiwano (buforowanie stdout? brak fflush?):" \
    "oczekiwano: $(tr '\n' '|' < "$exp")" "jest:       $(tr '\n' '|' < "$OUT")"
}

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

# check_idle <nazwa> <pid> -- przez 1 s bezczynnosci proces nie moze zuzywac CPU
# ani byc wybudzany (poll z krotkim limitem czasu tez jest aktywnym czekaniem)
check_idle() {
  local c0 c1 w0 w1
  c0=$(cpu_ticks "$2"); w0=$(wakeups "$2")
  sleep 1
  c1=$(cpu_ticks "$2"); w1=$(wakeups "$2")
  if [ $((c1 - c0)) -le 3 ] && [ $((w1 - w0)) -le 5 ]; then
    pass "$1 (w 1 s: $((c1 - c0)) tikow CPU, $((w1 - w0)) wybudzen)"
  else
    fail "$1" "w 1 s bezczynnosci: $((c1 - c0)) tikow CPU, $((w1 - w0)) wybudzen (aktywne czekanie?)"
  fi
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
  fail "$1" "nadal dziala $left proces(ow) programu (ktos nie czekal na dzieci?):" "$(pgrep -af -- "^$PROG( |$)" | head -3)"
  pkill -9 -f -- "^$PROG( |$)"
}

summary() {
  echo "   wynik: ${_PASS} OK, ${_FAIL} FAIL"
  [ "$_FAIL" -eq 0 ]
}
