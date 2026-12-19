/* Zadanie 2.1 -- uruchom. Rozwiazanie wzorcowe. */
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>

int main(int argc, char *argv[]) {
  if (argc < 2) {
    fprintf(stderr, "uzycie: %s PROGRAM [ARGUMENTY...]\n", argv[0]);
    return 1;
  }

  pid_t pid = fork();
  if (pid < 0) {
    perror("fork");
    return 1;
  }
  if (pid == 0) {
    /* argv + 1 to gotowa tablica {PROGRAM, ARG1, ..., NULL}. */
    execvp(argv[1], argv + 1);
    perror(argv[1]); /* tu jestesmy tylko, gdy exec sie nie udal */
    _exit(127);
  }

  int status;
  if (waitpid(pid, &status, 0) < 0) {
    perror("waitpid");
    return 1;
  }
  if (WIFEXITED(status)) {
    printf("exit %d\n", WEXITSTATUS(status));
    return WEXITSTATUS(status);
  }
  printf("signal %d\n", WTERMSIG(status));
  return 128 + WTERMSIG(status);
}
