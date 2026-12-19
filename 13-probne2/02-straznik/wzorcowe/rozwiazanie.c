/* P2.2 straznik: przepisuje wyjscie programu, zabija go po T ms ciszy */
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>

int main(int argc, char **argv) {
  if (argc < 3) {
    fprintf(stderr, "uzycie: %s T_MS PROGRAM [ARG...]\n", argv[0]);
    return 1;
  }
  int T = atoi(argv[1]);
  int p[2];
  pipe(p);
  pid_t pid = fork();
  if (pid == 0) {
    setpgid(0, 0); /* wlasna grupa: zabijemy tez wnuki */
    dup2(p[1], STDOUT_FILENO);
    close(p[0]);
    close(p[1]);
    execvp(argv[2], argv + 2);
    perror(argv[2]);
    _exit(127);
  }
  setpgid(pid, pid); /* takze w rodzicu: nie wiadomo, kto zdazy pierwszy */
  close(p[1]);

  struct pollfd pf = {p[0], POLLIN, 0};
  char buf[4096];
  for (;;) {
    /* limit czasu liczy sie od ostatnich danych: kazde poll zaczyna odliczanie od nowa */
    int r = poll(&pf, 1, T);
    if (r < 0 && errno == EINTR)
      continue;
    if (r == 0) {
      dprintf(STDOUT_FILENO, "straznik: cisza przez %d ms\n", T);
      kill(-pid, SIGKILL);
      break;
    }
    ssize_t n = read(p[0], buf, sizeof(buf));
    if (n <= 0)
      break; /* EOF: program (i wszyscy z jego rura) skonczyli pisac */
    write(STDOUT_FILENO, buf, n);
  }
  close(p[0]);

  int st;
  waitpid(pid, &st, 0);
  if (WIFEXITED(st))
    dprintf(STDOUT_FILENO, "straznik: kod %d\n", WEXITSTATUS(st));
  else
    dprintf(STDOUT_FILENO, "straznik: sygnal %d\n", WTERMSIG(st));
  return 0;
}
