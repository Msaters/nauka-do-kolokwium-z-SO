/* Zadanie 1.3 -- hetmani na procesach. Rozwiazanie wzorcowe. */
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>

static int n;
static int board[16]; /* board[i] = kolumna hetmana w wierszu i */

/* Czy hetman w wierszu k nie bije zadnego z wierszy 0..k-1? */
static int ok(int k) {
  for (int i = 0; i < k; i++)
    if (board[i] == board[k] || abs(board[i] - board[k]) == k - i)
      return 0;
  return 1;
}

/* Wiersze 0..k-1 sa ustawione poprawnie. */
static void solve(int k) {
  if (k == n) {
    char buf[64];
    int len = 0;
    for (int i = 0; i < n; i++)
      len += snprintf(buf + len, sizeof(buf) - len, i ? " %d" : "%d", board[i]);
    buf[len++] = '\n';
    write(STDOUT_FILENO, buf, len); /* jeden write = linie sie nie przeplataja */
    return;
  }

  pid_t pids[16];
  for (int j = 0; j < n; j++) {
    pids[j] = fork();
    if (pids[j] < 0) {
      perror("fork");
      exit(1);
    }
    if (pids[j] == 0) { /* dziecko probuje postawic hetmana w (k, j) */
      board[k] = j;
      if (ok(k))
        solve(k + 1);
      _exit(0); /* dziecko NIGDY nie wraca do petli rodzica */
    }
  }
  /* Rodzic grzebie wszystkie swoje dzieci. */
  for (int j = 0; j < n; j++)
    waitpid(pids[j], NULL, 0);
}

int main(int argc, char *argv[]) {
  if (argc != 2) {
    fprintf(stderr, "uzycie: %s N\n", argv[0]);
    return 1;
  }
  char *end;
  n = strtol(argv[1], &end, 10);
  if (*end != '\0' || n < 1 || n > 9) {
    fprintf(stderr, "N musi byc z zakresu 1..9\n");
    return 1;
  }
  solve(0);
  return 0;
}
