# Wspolny Makefile zadania. Kazde zadanie ma Makefile z jedna linia:
#   include ../../common/zadanie.mk
# Opcjonalnie przed nia: LDLIBS = ... (dodatkowe biblioteki), CPPFLAGS = -Ipliki (naglowki z pliki/)

CC      = gcc
CFLAGS  ?= -Wall -Wextra -std=gnu11 -g -O0
LDLIBS  ?=
COMMON  := $(dir $(lastword $(MAKEFILE_LIST)))

.PHONY: all test wzorcowe test-wzorcowe pdf clean niepusty

all: zadanie

zadanie: zadanie.c
	$(CC) $(CFLAGS) $(CPPFLAGS) -o $@ $< $(LDLIBS)

wzorcowe/rozwiazanie: wzorcowe/rozwiazanie.c
	$(CC) $(CFLAGS) $(CPPFLAGS) -o $@ $< $(LDLIBS)

wzorcowe: wzorcowe/rozwiazanie

niepusty:
	@if [ ! -s zadanie.c ]; then echo "$(notdir $(CURDIR)): zadanie.c jest pusty - napisz rozwiazanie"; exit 1; fi

test: niepusty zadanie
	@V=$(V) bash testy/test.sh ./zadanie

test-wzorcowe: wzorcowe/rozwiazanie
	@V=$(V) bash testy/test.sh ./wzorcowe/rozwiazanie

# Przebudowanie PDF-a z tresci (wymaga pdflatex z pakietem polski).
pdf: zadanie.tex
	TEXINPUTS=$(COMMON): pdflatex -interaction=nonstopmode -halt-on-error zadanie.tex >/dev/null
	TEXINPUTS=$(COMMON): pdflatex -interaction=nonstopmode -halt-on-error zadanie.tex >/dev/null
	rm -f zadanie.aux zadanie.log zadanie.out

clean:
	rm -f zadanie wzorcowe/rozwiazanie zadanie.aux zadanie.log zadanie.out
