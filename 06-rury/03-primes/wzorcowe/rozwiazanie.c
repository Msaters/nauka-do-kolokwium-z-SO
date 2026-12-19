/* Zadanie 6.3 -- sito Eratostenesa na lancuchu procesow. Rozwiazanie wzorcowe. */
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>

/* Filtr: czyta liczby z 'in' (wolajacy konczy proces po powrocie). Pierwsza to liczba pierwsza p -- wypisuje ja.
 * Kolejne niepodzielne przez p przekazuje nastepnemu filtrowi (tworzonemu leniwie). */
static void filter(int in) {
  int p, x;
  if (read(in, &p, sizeof(p)) != sizeof(p))
    return; /* brak liczb */
  dprintf(STDOUT_FILENO, "%d\n", p); /* bez bufora stdio: zaraz bedzie fork */

  int fds[2];
  pid_t next = -1;
  while (read(in, &x, sizeof(x)) == sizeof(x)) {
    if (x % p == 0)
      continue;
    if (next == -1) { /* pierwsza liczba do przekazania -- tworzymy nastepny filtr */
      pipe(fds);
      next = fork();
      if (next == 0) {
        close(in);
        close(fds[1]);
        filter(fds[0]);
        _exit(0); /* dziecko nigdy nie wraca do petli rodzica */
      }
      close(fds[0]);
    }
    write(fds[1], &x, sizeof(x));
  }
  close(in);
  if (next != -1) {
    close(fds[1]); /* nastepny filtr dostanie EOF */
    waitpid(next, NULL, 0);
  }
}

int main(int argc, char *argv[]) {
  char *end;
  long n = argc == 2 ? strtol(argv[1], &end, 10) : 0;
  if (argc != 2 || *end != '\0' || n < 2 || n > 100000) {
    fprintf(stderr, "uzycie: %s N (2..100000)\n", argv[0]);
    return 1;
  }

  int gen[2];
  pipe(gen);
  pid_t g = fork();
  if (g == 0) { /* generator */
    close(gen[0]);
    for (int i = 2; i <= n; i++)
      write(gen[1], &i, sizeof(i));
    close(gen[1]);
    _exit(0);
  }
  pid_t f = fork();
  if (f == 0) { /* poczatek lancucha filtrow */
    close(gen[1]);
    filter(gen[0]);
    _exit(0);
  }
  close(gen[0]);
  close(gen[1]);
  waitpid(g, NULL, 0);
  waitpid(f, NULL, 0);
  return 0;
}
