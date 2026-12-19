/* P2.1 sumy-dzieci: N procesow liczy sumy czesciowe, wyniki rurami do rodzica */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>

#define MAXN 64

int main(int argc, char **argv) {
  int n = argc == 3 ? atoi(argv[1]) : 0;
  if (n < 1 || n > MAXN) {
    fprintf(stderr, "uzycie: %s N PLIK (1 <= N <= %d)\n", argv[0], MAXN);
    return 1;
  }
  if (access(argv[2], R_OK) < 0) {
    perror(argv[2]);
    return 1;
  }

  int rd[MAXN];
  pid_t pid[MAXN];
  for (int i = 0; i < n; i++) {
    int p[2];
    pipe(p);
    pid[i] = fork();
    if (pid[i] == 0) {
      close(p[0]);
      for (int j = 0; j < i; j++) /* rury starszego rodzenstwa nie sa nam potrzebne */
        close(rd[j]);
      /* kazde dziecko otwiera plik samo: wlasny kursor, niezalezny od innych */
      FILE *f = fopen(argv[2], "r");
      long x, sum = 0;
      for (long k = 0; f && fscanf(f, "%ld", &x) == 1; k++)
        if (k % n == i)
          sum += x;
      dprintf(p[1], "%ld\n", sum);
      _exit(0);
    }
    close(p[1]);
    rd[i] = p[0];
  }

  /* dopiero gdy wszystkie dzieci dzialaja, zbieramy wyniki po kolei */
  long total = 0;
  for (int i = 0; i < n; i++) {
    char buf[64];
    ssize_t len = 0, r;
    while (len < (ssize_t)sizeof(buf) - 1 && (r = read(rd[i], buf + len, sizeof(buf) - 1 - len)) > 0)
      len += r;
    buf[len] = '\0';
    long s = strtol(buf, NULL, 10);
    close(rd[i]);
    waitpid(pid[i], NULL, 0);
    printf("dziecko %d: %ld\n", i, s);
    total += s;
  }
  printf("suma: %ld\n", total);
  return 0;
}
