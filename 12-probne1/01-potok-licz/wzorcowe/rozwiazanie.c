/* P1.1 potok-licz: wc na wyjsciu uruchomionego programu */
#include <ctype.h>
#include <stdio.h>
#include <sys/wait.h>
#include <unistd.h>

int main(int argc, char **argv) {
  if (argc < 2) {
    fprintf(stderr, "uzycie: %s PROGRAM [ARG...]\n", argv[0]);
    return 1;
  }
  int p[2];
  if (pipe(p) < 0) {
    perror("pipe");
    return 1;
  }
  pid_t pid = fork();
  if (pid == 0) {
    dup2(p[1], STDOUT_FILENO);
    close(p[0]);
    close(p[1]);
    execvp(argv[1], argv + 1);
    perror(argv[1]);
    _exit(127);
  }
  close(p[1]); /* inaczej nigdy nie dostaniemy EOF */

  long lines = 0, words = 0, bytes = 0;
  int inword = 0; /* slowo moze sie ciagnac przez granice odczytow */
  char buf[4096];
  ssize_t n;
  while ((n = read(p[0], buf, sizeof(buf))) > 0) {
    bytes += n;
    for (ssize_t i = 0; i < n; i++) {
      unsigned char c = buf[i];
      if (c == '\n')
        lines++;
      if (isspace(c))
        inword = 0;
      else if (!inword) {
        inword = 1;
        words++;
      }
    }
  }
  close(p[0]);

  int st;
  waitpid(pid, &st, 0);
  printf("linie: %ld, slowa: %ld, bajty: %ld\n", lines, words, bytes);
  if (WIFEXITED(st))
    printf("kod: %d\n", WEXITSTATUS(st));
  else
    printf("sygnal: %d\n", WTERMSIG(st));
  return 0;
}
