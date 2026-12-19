/* Zadanie 1.1 -- drzewo. Rozwiazanie wzorcowe. */
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>

int main(int argc, char *argv[]) {
  if (argc != 2) {
    fprintf(stderr, "uzycie: %s N\n", argv[0]);
    return 1;
  }
  char *end;
  long n = strtol(argv[1], &end, 10);
  if (*end != '\0' || n < 1 || n > 50) {
    fprintf(stderr, "N musi byc z zakresu 1..50\n");
    return 1;
  }

  printf("start %ld\n", n);
  /* Bez tego dzieci odziedzicza niepusty bufor stdout i wypisza "start" jeszcze raz. */
  fflush(stdout);

  pid_t pid[50];
  for (int i = 0; i < n; i++) {
    pid[i] = fork();
    if (pid[i] < 0) {
      perror("fork");
      exit(1);
    }
    if (pid[i] == 0) { /* dziecko */
      if (i % 4 == 3)
        kill(getpid(), SIGUSR1); /* domyslna akcja: zakonczenie procesu */
      _exit((i * i) % 256);
    }
  }

  /* Rodzic: czekamy na dzieci w kolejnosci tworzenia. */
  for (int i = 0; i < n; i++) {
    int status;
    if (waitpid(pid[i], &status, 0) < 0) {
      perror("waitpid");
      exit(1);
    }
    if (WIFEXITED(status))
      printf("dziecko %d: exit %d\n", i, WEXITSTATUS(status));
    else if (WIFSIGNALED(status))
      printf("dziecko %d: signal %d\n", i, WTERMSIG(status));
  }
  printf("koniec\n");
  return 0;
}
