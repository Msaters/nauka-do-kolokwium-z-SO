# Nauka do kolokwium z SO

Zestaw 46 zadań praktycznych w C do przygotowania się do kolokwium z **Systemów operacyjnych**.
Zadania są oparte na listach 0–9, obu pracowniach (sterownik i ext2) i przykładowym kolokwium. Zaczynają się od `read`/`write` i `fork`, a kończą na łączeniu rur, `poll`, `timerfd`, `signalfd` i czytaniu obrazu ext2.

Na kolokwium trzeba napisać od zera cały program (do ok. 100 linii C, ok. 30 minut na zadanie) i ma się do dyspozycji tylko `man`. Każde zadanie tutaj jest zbudowane tak samo:

- treść w stylu kolokwium,
- pusty plik `zadanie.c`, w którym piszesz rozwiązanie,
- automatyczne testy uruchamiane przez `make test`, które jak sprawdzaczka patrzą tylko na stdout i kod wyjścia,
- rozwiązanie wzorcowe, które korzysta tylko z funkcji z list i pracowni (bez `csapp` i innych bibliotek pomocniczych).

> To nieoficjalne materiały do nauki, nie od prowadzących. Rozwiązania wzorcowe to jedno z możliwych podejść. Jeśli znajdziesz błąd w treści albo w teście, otwórz issue.

## Szybki start

```sh
git clone https://github.com/Msaters/nauka-do-kolokwium-z-SO.git
cd nauka-do-kolokwium-z-SO
make test-wzorcowe          # sprawdzenie, że wszystko działa: na końcu "Wzorcowe zaliczone: 46"
```

Potem otwórz `00-io/01-mycat/zadanie.pdf`, napisz rozwiązanie w `00-io/01-mycat/zadanie.c` i w tym folderze uruchom `make test`.

### Wymagania

- Linux. Testy korzystają z `/proc`, kolejek fifo, `signalfd` i `timerfd`, więc nie zadziałają na macOS ani w samym Windowsie. WSL2 powinien wystarczyć, ale nie był sprawdzany.
- `gcc`, `make`, `bash` i `pgrep`:
  - Ubuntu/Debian: `sudo apt install build-essential procps`
  - Arch/Manjaro: `sudo pacman -S base-devel procps-ng`
  - Fedora: `sudo dnf install gcc make procps-ng`
- Opcjonalnie: `strace` (dodatkowe testy w 1.1, 1.3 i P2.1: czy procesy powstają naprawdę i jednocześnie). `nm` z binutils jest zwykle zainstalowany razem z `gcc`; testy sprawdzają nim zakazy z treści (np. `sleep`, stdio, `access`). Bez tych programów te testy są pomijane.
- PDF-y są już w repozytorium. LaTeX (`pdflatex` z pakietem polskim) jest potrzebny tylko, jeśli chcesz je przebudować.

## Jak wygląda zadanie

Każde zadanie jest w osobnym folderze `NN-modul/NN-nazwa/`:

| Plik | Co to jest |
| --- | --- |
| `zadanie.pdf` | strona 1: treść jak na kolokwium; dalej: wyjaśnienie mechanizmu, pułapki i wskazówki |
| `zadanie.c` | pusty plik: tu piszesz rozwiązanie od zera |
| `pliki/` | pliki potrzebne w zadaniu (jeśli są) |
| `testy/test.sh` | testy |
| `wzorcowe/rozwiazanie.c` | rozwiązanie wzorcowe: zaglądaj dopiero po swojej próbie |
| `zadanie.tex` | źródło PDF-a |

W folderze każdego modułu (np. `01-procesy/`) jest też `sprawdzane_wymogi.pdf`: jedna strona o tym, czego się w module nauczysz i dlaczego (powiązania z listami, pracowniami i przykładowym kolokwium), a pod spodem wymogi każdego zadania w kilku zdaniach. Warto ją przeczytać przed pierwszym zadaniem modułu.

Wynik `make test` wygląda tak. Przy każdym niezaliczonym teście widać, jak program został uruchomiony (argumenty i stdin), oraz porównanie stdout linia po linii. stderr nie jest sprawdzany, więc możesz na nim wypisywać komunikaty diagnostyczne. Test pokazuje z niego tylko pierwszą linię, a całość pokaże `make test V=1`.

```
== 01-mycat: Twoje rozwiązanie
  ✗ jeden plik
      Uruchomiono: ./zadanie a.txt
      stdout różni się od oczekiwanego:
              linia  oczekiwano                         Twój program
            ✗     1  Ala ma kota.                       x
            ✗     2  Kot ma Ale.                        (brak linii)
  ✓ jeden plik: kod 0
  ...
   Wynik: zaliczone 1 z 10 testów.
```

Testy sprawdzają też rzeczy, których nie widać w wyjściu: aktywne czekanie (zużycie procesora przez program, który ma tylko czekać), natychmiastowość reakcji, zombie, procesy, które zostały po zakończeniu programu, i niezamknięte deskryptory.

## Jak się uczyć

1. Przeczytaj pierwszą stronę PDF-a: to treść w stylu kolokwium. Dalsze strony (materiały, wskazówki) czytaj dopiero po próbie albo gdy utkniesz.
2. Pisz od pustego pliku i mierz czas. Korzystaj tylko z `man` (np. `man 2 read`, `man -k pipe`), tak jak na kolokwium.
3. Uruchamiaj `make test` i poprawiaj, aż wszystko będzie `[OK]`.
4. Dopiero potem porównaj swoje rozwiązanie z `wzorcowe/rozwiazanie.c`.
5. Zadania z poziomu C po kilku dniach napisz jeszcze raz od zera.
6. Na koniec zrób próbne kolokwia: 3 zadania w 150 minut, bez zaglądania do wzorcówek.

Do szybkiego przypomnienia funkcji służy `slowniczek/`: `slowniczek.pdf` (6 stron: funkcje z opisami i typowe wzorce kodu) oraz `sciaga.pdf` (jedna strona).

## Zawartość

Poziomy w nagłówku PDF-a: **A**: rozgrzewka, **B**: typowe zadanie z kolokwium, **C**: trudniejsze, łączy kilka mechanizmów.

| Moduł | Zadania | Najważniejsze funkcje |
| --- | --- | --- |
| `00-io` | mycat, sumlines, plikbaza | `open`, `read`, `write`, `lseek`, `strtol` |
| `01-procesy` | drzewo, fileref, hetmani | `fork`, `waitpid`, wspólna pozycja w pliku |
| `02-exec` | uruchom, rownolegle | `execvp`, `WEXITSTATUS`, `WTERMSIG` |
| `03-grupy` | reaper | `setpgid`, `kill(-pgid)`, `prctl(PR_SET_CHILD_SUBREAPER)` |
| `04-sygnaly` | licznik, pilka, readnum, demand | `sigaction`, `sigprocmask`, `sigsuspend`, `siglongjmp`, `mmap` |
| `05-deskryptory` | przekieruj, blokada, innocent | `dup2`, `O_CLOEXEC`, `O_EXCL`, `/proc/self/fd` |
| `06-rury` | potok2, potok, primes | `pipe`, zamykanie końców, `SIGPIPE` |
| `07-gniazda` | echo, mergesort | `socketpair`, `shutdown` |
| `08-poll` | dwa źródła, **suma z kolejek fifo** (zadanie z przykładowego kolokwium), okresy, sygnały jako dane, opiekun aplikacji (pierwsza pracownia w pigułce) | `poll`, `mkfifo`, `timerfd`, `signalfd`, `pread` |
| `09-stdio` | tryby buforowania, przerwij i zapisz | `setvbuf`, `fflush`, `exit` a `_exit` |
| `10-pliki` | plik z dziurami, listdir, prawa dostępu, drzewo katalogów | `pwrite`, `ftruncate`, `fstatat`, `readlinkat`, `getpwuid`, `getgroups`, `scandir` |
| `11-ext2` | superblok i grupy, ext2cat (druga pracownia w pigułce) | `pread` po obrazie dysku |
| `12-probne1` … `15-probne4` | próbne kolokwia po 3 zadania; czwarte z gniazdami, ext2 i jednym trudniejszym zadaniem | wszystko powyżej |

W zadaniach ext2 gotowe struktury są w `pliki/ext2.h`: dołącz je przez `#include "ext2.h"` (Makefile dodaje `-Ipliki`). Obrazy dysku `pliki/obraz.img` i `pliki/obraz2.img` są w repozytorium, więc nie trzeba niczego montować ani mieć uprawnień roota.

### Próbne kolokwia

W każdym folderze `NN-probneK/` jest `kolokwium.pdf`: 3 zadania na 150 minut, jak na prawdziwym kolokwium. Rozwiązujesz w `NN-nazwa/zadanie.c` i testujesz `make test` w folderze zadania. Pełne treści ze wskazówkami są w `zadanie.pdf` każdego zadania, a `sprawdzane_wymogi.pdf` w folderze kolokwium opisuje zestaw i wymogi trzech zadań, bez podpowiedzi rozwiązania.

## Polecenia

W folderze zadania:

- `make test` kompiluje `zadanie.c` i uruchamia testy,
- `make test V=1` robi to samo, ale przy niezaliczonych testach pokazuje całe stderr programu,
- `make test-wzorcowe` uruchamia te same testy na rozwiązaniu wzorcowym,
- `make clean` usuwa skompilowane pliki,
- `make pdf` przebudowuje PDF.

W głównym folderze repozytorium:

- `make postep` pokazuje tabelkę: które zadania są zaliczone, które nie, a których jeszcze nie zacząłeś,
- `make test` uruchamia testy wszystkich zadań, a `make test M=08` tylko modułu 08,
- `make test-wzorcowe` sprawdza wszystkie rozwiązania wzorcowe,
- `make pdf` przebudowuje wszystkie PDF-y (zadania, opisy modułów, próbne kolokwia, słowniczek i ściągę).

Kompilacja: `gcc -Wall -Wextra -std=gnu11 -g`.

Testy zależne od czasu mają spory zapas, ale na mocno obciążonym komputerze mogą wyjątkowo nie przejść. Wtedy uruchom je jeszcze raz.

## Swoje rozwiązania

Najprościej zrobić fork albo po prostu sklonować repozytorium i commitować swoje pliki `zadanie.c`. Skompilowane programy są w `.gitignore`. Nowe wersje zadań pobierzesz przez `git pull`.

## Proponowany plan (ok. 2 tygodnie)

| Dni | Co |
| --- | --- |
| 1–4 | moduły 00–04 (13 zadań) |
| 5–8 | moduły 05–08 (13 zadań, w tym 8.2 z przykładowego kolokwium) |
| 9–10 | moduły 09–11 (8 zadań) |
| 11–13 | próbne kolokwia 1–4, każde w 150 minut |
| dalej | powtórki: zadania z poziomu C i to, co nie przeszło testów, od zera |
