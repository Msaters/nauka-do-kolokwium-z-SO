/* Zadanie 6.2 -- potok dowolnej dlugosci: A : B : C ... [> PLIK]. Rozwiazanie wzorcowe. */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

#define MAXCMD 16

int main(int argc, char *argv[]) {
  int outfd = -1;
  /* Opcjonalne "> PLIK" na koncu. */
  if (argc >= 3 && strcmp(argv[argc - 2], ">") == 0) {
    outfd = open(argv[argc - 1], O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (outfd < 0) {
      perror(argv[argc - 1]);
      return 1;
    }
    argv[argc - 2] = NULL;
    argc -= 2;
  }

  /* Rozcinamy argv na polecenia w miejscach ":". */
  char **cmd[MAXCMD];
  int n = 0;
  cmd[n++] = argv + 1;
  for (int i = 1; i < argc; i++) {
    if (strcmp(argv[i], ":") == 0) {
      if (n == MAXCMD) {
        fprintf(stderr, "za duzo polecen\n");
        return 1;
      }
      argv[i] = NULL;
      cmd[n++] = argv + i + 1;
    }
  }
  for (int i = 0; i < n; i++)
    if (cmd[i][0] == NULL) {
      fprintf(stderr, "puste polecenie\n");
      return 1;
    }

  pid_t pids[MAXCMD];
  int prev = -1; /* koniec do czytania rury od poprzedniego polecenia */
  for (int i = 0; i < n; i++) {
    int fds[2] = {-1, -1};
    if (i < n - 1 && pipe(fds) < 0) {
      perror("pipe");
      return 1;
    }
    pids[i] = fork();
    if (pids[i] == 0) {
      if (prev != -1)
        dup2(prev, STDIN_FILENO);
      if (i < n - 1)
        dup2(fds[1], STDOUT_FILENO);
      else if (outfd != -1)
        dup2(outfd, STDOUT_FILENO);
      /* Po dup2 zamykamy wszystkie oryginaly. */
      if (prev != -1)
        close(prev);
      if (i < n - 1) {
        close(fds[0]);
        close(fds[1]);
      }
      if (outfd != -1)
        close(outfd);
      execvp(cmd[i][0], cmd[i]);
      perror(cmd[i][0]);
      _exit(127);
    }
    /* Rodzic: poprzedni koniec juz niepotrzebny, koniec do pisania tez. */
    if (prev != -1)
      close(prev);
    if (i < n - 1) {
      close(fds[1]);
      prev = fds[0];
    }
  }
  if (outfd != -1)
    close(outfd);

  int status = 0;
  for (int i = 0; i < n; i++) {
    int st;
    waitpid(pids[i], &st, 0);
    if (i == n - 1)
      status = st;
  }
  return WIFEXITED(status) ? WEXITSTATUS(status) : 128 + WTERMSIG(status);
}
