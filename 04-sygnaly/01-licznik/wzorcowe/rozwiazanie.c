/* Zadanie 4.1 -- licznik sygnalow. Rozwiazanie wzorcowe. */
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

/* Procedury obslugi tylko ustawiaja flagi -- cala reszta w petli glownej. */
static volatile sig_atomic_t usr1_count = 0;
static volatile sig_atomic_t got_usr2 = 0;
static volatile sig_atomic_t got_term = 0;

static void handler(int sig) {
  if (sig == SIGUSR1)
    usr1_count++;
  else if (sig == SIGUSR2)
    got_usr2 = 1;
  else if (sig == SIGTERM)
    got_term = 1;
}

int main(void) {
  setvbuf(stdout, NULL, _IONBF, 0);

  /* Blokujemy sygnaly: beda dostarczane tylko wewnatrz sigsuspend. */
  sigset_t block, old;
  sigemptyset(&block);
  sigaddset(&block, SIGUSR1);
  sigaddset(&block, SIGUSR2);
  sigaddset(&block, SIGTERM);
  sigprocmask(SIG_BLOCK, &block, &old);

  struct sigaction sa = {0};
  sa.sa_handler = handler;
  sigemptyset(&sa.sa_mask);
  sigaction(SIGUSR1, &sa, NULL);
  sigaction(SIGUSR2, &sa, NULL);
  sigaction(SIGTERM, &sa, NULL);

  printf("gotowy\n");
  for (;;) {
    /* Atomowo: odblokuj sygnaly i spij. Brak wyscigu "sprawdz flage -> pause". */
    sigsuspend(&old);
    if (got_usr2) {
      got_usr2 = 0;
      printf("usr1: %d\n", (int)usr1_count);
    }
    if (got_term) {
      printf("koniec: %d\n", (int)usr1_count);
      return 0;
    }
  }
}
