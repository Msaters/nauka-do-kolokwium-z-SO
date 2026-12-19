/* Zadanie 5.1 -- przekieruj (jak "PROGRAM > PLIK" w powloce). Rozwiazanie wzorcowe. */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

int main(int argc, char *argv[]) {
  int append = 0, i = 1;
  if (argc > 1 && strcmp(argv[1], "-a") == 0) {
    append = 1;
    i = 2;
  }
  if (argc - i < 2) {
    fprintf(stderr, "uzycie: %s [-a] PLIK PROGRAM [ARG...]\n", argv[0]);
    return 1;
  }
  const char *path = argv[i];
  char **cmd = argv + i + 1;

  int flags = O_WRONLY | O_CREAT | (append ? O_APPEND : O_TRUNC);
  int fd = open(path, flags, 0644);
  if (fd < 0) {
    perror(path);
    return 1;
  }

  pid_t pid = fork();
  if (pid == 0) {
    dup2(fd, STDOUT_FILENO); /* stdout dziecka = plik */
    close(fd);               /* oryginal nie jest juz potrzebny */
    execvp(cmd[0], cmd);
    perror(cmd[0]);
    _exit(127);
  }
  close(fd);

  int status;
  waitpid(pid, &status, 0);
  if (WIFEXITED(status))
    printf("exit %d\n", WEXITSTATUS(status));
  else
    printf("signal %d\n", WTERMSIG(status));
  return 0;
}
