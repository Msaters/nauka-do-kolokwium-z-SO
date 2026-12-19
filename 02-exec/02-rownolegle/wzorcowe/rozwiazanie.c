/* Zadanie 2.2 -- rownolegle. Rozwiazanie wzorcowe. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

#define MAXK 16
#define MAXARGS 16

static pid_t slot_pid[MAXK]; /* 0 = wolne miejsce */
static int slot_nr[MAXK];
static int running = 0;

/* Czeka na dowolne dziecko i wypisuje jego wynik. */
static void reap_one(void) {
  int status;
  pid_t pid = wait(&status);
  if (pid < 0) {
    perror("wait");
    exit(1);
  }
  for (int i = 0; i < MAXK; i++) {
    if (slot_pid[i] != pid)
      continue;
    if (WIFEXITED(status))
      printf("[%d] exit %d\n", slot_nr[i], WEXITSTATUS(status));
    else
      printf("[%d] signal %d\n", slot_nr[i], WTERMSIG(status));
    fflush(stdout);
    slot_pid[i] = 0;
    running--;
    return;
  }
}

int main(int argc, char *argv[]) {
  char *end;
  long k = argc == 2 ? strtol(argv[1], &end, 10) : 0;
  if (argc != 2 || *end != '\0' || k < 1 || k > MAXK) {
    fprintf(stderr, "uzycie: %s K (1..%d)\n", argv[0], MAXK);
    return 1;
  }

  char line[1024];
  int nr = 0;
  while (fgets(line, sizeof(line), stdin)) {
    char *args[MAXARGS + 1];
    int n = 0;
    for (char *w = strtok(line, " \t\n"); w && n < MAXARGS; w = strtok(NULL, " \t\n"))
      args[n++] = w;
    args[n] = NULL;
    if (n == 0)
      continue; /* pusta linia */
    nr++;

    if (running == k)
      reap_one(); /* brak miejsca: czekamy, az ktores sie skonczy */

    pid_t pid = fork();
    if (pid < 0) {
      perror("fork");
      exit(1);
    }
    if (pid == 0) {
      execvp(args[0], args);
      perror(args[0]);
      _exit(127);
    }
    for (int i = 0; i < MAXK; i++)
      if (slot_pid[i] == 0) {
        slot_pid[i] = pid;
        slot_nr[i] = nr;
        break;
      }
    running++;
  }
  while (running > 0)
    reap_one();
  return 0;
}
