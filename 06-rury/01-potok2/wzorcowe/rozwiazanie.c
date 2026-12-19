/* Zadanie 6.1 -- potok dwoch polecen: A ... : B ... Rozwiazanie wzorcowe. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

int main(int argc, char *argv[]) {
  /* Szukamy separatora ":" i rozcinamy argv na dwie tablice zakonczone NULL. */
  int sep = 0;
  for (int i = 1; i < argc; i++)
    if (strcmp(argv[i], ":") == 0) {
      sep = i;
      break;
    }
  if (sep <= 1 || sep == argc - 1) {
    fprintf(stderr, "uzycie: %s A [ARG...] : B [ARG...]\n", argv[0]);
    return 1;
  }
  argv[sep] = NULL;
  char **cmd1 = argv + 1, **cmd2 = argv + sep + 1;

  int fds[2];
  if (pipe(fds) < 0) {
    perror("pipe");
    return 1;
  }

  pid_t p1 = fork();
  if (p1 == 0) { /* A: stdout -> rura */
    dup2(fds[1], STDOUT_FILENO);
    close(fds[0]);
    close(fds[1]);
    execvp(cmd1[0], cmd1);
    perror(cmd1[0]);
    _exit(127);
  }
  pid_t p2 = fork();
  if (p2 == 0) { /* B: stdin <- rura */
    dup2(fds[0], STDIN_FILENO);
    close(fds[0]);
    close(fds[1]);
    execvp(cmd2[0], cmd2);
    perror(cmd2[0]);
    _exit(127);
  }
  /* Rodzic MUSI zamknac oba konce: inaczej B nigdy nie zobaczy EOF,
   * a A nie dostanie SIGPIPE, gdy B skonczy wczesniej. */
  close(fds[0]);
  close(fds[1]);

  int st1, st2;
  waitpid(p1, &st1, 0);
  waitpid(p2, &st2, 0);
  return WIFEXITED(st2) ? WEXITSTATUS(st2) : 128 + WTERMSIG(st2);
}
