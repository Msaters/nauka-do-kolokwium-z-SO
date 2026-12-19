/* Zadanie 4.2 -- pilka (cycle). Rozwiazanie wzorcowe. */
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>

static void ball(int sig) { (void)sig; } /* sam fakt dostarczenia nas budzi */

static long parse(const char *s, long lo, long hi) {
  char *end;
  long v = strtol(s, &end, 10);
  if (*end != '\0' || v < lo || v > hi) {
    fprintf(stderr, "zly argument: %s\n", s);
    exit(1);
  }
  return v;
}

int main(int argc, char *argv[]) {
  if (argc != 3) {
    fprintf(stderr, "uzycie: %s N R\n", argv[0]);
    return 1;
  }
  int n = parse(argv[1], 1, 20), r = parse(argv[2], 1, 100);
  setvbuf(stdout, NULL, _IONBF, 0);

  /* SIGUSR1 zablokowany PRZED fork: dzieci dziedzicza maske, wiec pilka
   * wyslana zanim dziecko zacznie czekac nie zginie, tylko bedzie oczekiwac. */
  sigset_t block, old;
  sigemptyset(&block);
  sigaddset(&block, SIGUSR1);
  sigprocmask(SIG_BLOCK, &block, &old);
  struct sigaction sa = {0};
  sa.sa_handler = ball;
  sigaction(SIGUSR1, &sa, NULL);

  pid_t pids[20];
  for (int i = 0; i < n; i++) {
    pids[i] = fork();
    if (pids[i] == 0) {
      pid_t next = (i == 0) ? getppid() : pids[i - 1]; /* starszy brat albo tata */
      for (;;) {
        sigsuspend(&old); /* czekamy na pilke */
        printf("dziecko %d: pilka\n", i);
        kill(next, SIGUSR1);
      }
    }
  }

  for (int k = 1; k <= r; k++) {
    printf("rodzic: runda %d\n", k);
    kill(pids[n - 1], SIGUSR1); /* rzut do najmlodszego */
    sigsuspend(&old);           /* pilka wraca od najstarszego */
  }
  printf("rodzic: koniec\n");
  for (int i = 0; i < n; i++)
    kill(pids[i], SIGTERM);
  for (int i = 0; i < n; i++)
    waitpid(pids[i], NULL, 0);
  return 0;
}
