/* Zadanie 4.4 -- demand paging w przestrzeni uzytkownika. Rozwiazanie wzorcowe. */
#include <errno.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

#define PAGE 4096UL
#define ADDR_START 0x10000000UL
#define ADDR_END (ADDR_START + 16 * PAGE)

/* Wypisanie "tekst0x<hex>tekst\n" samym write -- printf nie jest async-signal-safe. */
static void say(const char *a, uintptr_t x, const char *b) {
  char buf[128], hex[32];
  int n = 0, h = 0;
  do {
    hex[h++] = "0123456789abcdef"[x % 16];
    x /= 16;
  } while (x);
  for (const char *p = a; *p; p++)
    buf[n++] = *p;
  buf[n++] = '0';
  buf[n++] = 'x';
  while (h)
    buf[n++] = hex[--h];
  for (const char *p = b; *p; p++)
    buf[n++] = *p;
  buf[n++] = '\n';
  write(STDOUT_FILENO, buf, n);
}

static void sigsegv_handler(int sig, siginfo_t *si, void *uc) {
  (void)uc;
  uintptr_t addr = (uintptr_t)si->si_addr;
  void *page = (void *)(addr & ~(PAGE - 1));

  if (addr < ADDR_START || addr >= ADDR_END) {
    say("poza zakresem ", addr, "");
    /* Przywroc domyslna akcje i wroc: instrukcja wykona sie ponownie
     * i jadro zabije proces sygnalem SIGSEGV -- kod wyjscia jak przy zabiciu. */
    signal(sig, SIG_DFL);
    return;
  }
  if (si->si_code == SEGV_MAPERR) {
    say("MAPERR ", (uintptr_t)page, ": mapuje strone");
    mmap(page, PAGE, PROT_READ | PROT_WRITE, MAP_FIXED | MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
  } else if (si->si_code == SEGV_ACCERR) {
    say("ACCERR ", (uintptr_t)page, ": odblokowuje zapis");
    mprotect(page, PAGE, PROT_READ | PROT_WRITE);
  }
}

int main(int argc, char *argv[]) {
  setvbuf(stdout, NULL, _IONBF, 0);

  /* Strony z argumentow: zmapowane tylko do odczytu. */
  for (int i = 1; i < argc; i++) {
    long p = strtol(argv[i], NULL, 10);
    if (p < 0 || p >= 16) {
      fprintf(stderr, "zly numer strony: %s\n", argv[i]);
      return 1;
    }
    void *a = mmap((void *)(ADDR_START + p * PAGE), PAGE, PROT_READ,
                   MAP_FIXED | MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (a == MAP_FAILED) {
      perror("mmap");
      return 1;
    }
  }

  struct sigaction sa = {0};
  sa.sa_sigaction = sigsegv_handler;
  sa.sa_flags = SA_SIGINFO;
  sigemptyset(&sa.sa_mask);
  sigaction(SIGSEGV, &sa, NULL);

  char line[128];
  while (fgets(line, sizeof(line), stdin)) {
    char *end;
    errno = 0;
    unsigned long addr = strtoul(line, &end, 16);
    if (end == line || errno == ERANGE) {
      fprintf(stderr, "zly adres: %s", line);
      continue;
    }
    *(volatile char *)addr = 1; /* zapis, ktory moze wywolac SIGSEGV */
    printf("ok 0x%lx\n", addr);
  }
  return 0;
}
