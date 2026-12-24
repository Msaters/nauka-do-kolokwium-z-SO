# Glowny Makefile sciezki zadan.
#   make test            -- testy Twoich rozwiazan (zadanie.c) we wszystkich zadaniach
#   make test M=04       -- tylko modul 04
#   make postep          -- tabelka: ktore zadania przechodza testy
#   make test-wzorcowe   -- testy rozwiazan wzorcowych (sprawdzenie, ze testy dzialaja)
#   make pdf             -- przebudowanie wszystkich PDF-ow (wymaga pdflatex)
#   make clean

ZADANIA := $(sort $(wildcard [0-9][0-9]-*/[0-9][0-9]-*/Makefile))
ifdef M
ZADANIA := $(filter $(M)-%,$(ZADANIA))
endif
DIRS := $(patsubst %/Makefile,%,$(ZADANIA))
MK   := $(MAKE) -s --no-print-directory

.PHONY: test test-wzorcowe postep pdf clean

test:
	@ok=0; bad=0; for d in $(DIRS); do \
	  if $(MK) -C $$d test; then ok=$$((ok+1)); else bad=$$((bad+1)); fi; \
	done; echo; echo "Zadania zaliczone: $$ok, niezaliczone: $$bad"

test-wzorcowe:
	@ok=0; bad=0; for d in $(DIRS); do \
	  if $(MK) -C $$d test-wzorcowe; then ok=$$((ok+1)); else bad=$$((bad+1)); fi; \
	done; echo; echo "Wzorcowe zaliczone: $$ok, niezaliczone: $$bad"

postep:
	@for d in $(DIRS); do \
	  if [ ! -s $$d/zadanie.c ]; then s="nie zaczete"; \
	  elif $(MK) -C $$d test >/dev/null 2>&1; then s="OK"; \
	  else s="FAIL"; fi; \
	  printf '%-40s %s\n' "$$d" "$$s"; \
	done

PROBNE := $(wildcard [0-9][0-9]-probne*/kolokwium.tex)

pdf:
	@for d in $(DIRS); do $(MK) -C $$d pdf || exit 1; done
	@for f in $(PROBNE); do d=$$(dirname $$f); \
	  (cd $$d && for i in 1 2; do TEXINPUTS=../common: pdflatex -interaction=nonstopmode \
	    -halt-on-error kolokwium.tex >/dev/null || exit 1; done; \
	    for i in 1 2; do TEXINPUTS=../common: pdflatex -interaction=nonstopmode \
	    -halt-on-error sprawdzane_wymogi.tex >/dev/null || exit 1; done; \
	    rm -f kolokwium.aux kolokwium.log kolokwium.out \
	      sprawdzane_wymogi.aux sprawdzane_wymogi.log sprawdzane_wymogi.out) || exit 1; done
	@cd slowniczek && for f in slowniczek sciaga; do for i in 1 2; do \
	  TEXINPUTS=../common: pdflatex -interaction=nonstopmode -halt-on-error $$f.tex >/dev/null || exit 1; \
	  done; rm -f $$f.aux $$f.log $$f.out; done

clean:
	@for d in $(DIRS); do $(MK) -C $$d clean; done
