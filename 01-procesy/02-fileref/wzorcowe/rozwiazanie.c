/* Zadanie 1.2 -- fileref. Rozwiazanie wzorcowe. */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>

static long pos(int fd) { return (long)lseek(fd, 0, SEEK_CUR); }

/* Czyta 4 bajty i zwraca je jako napis (statyczny bufor). */
static const char *read4(int fd) {
  static char buf[5];
  ssize_t n = read(fd, buf, 4);
  buf[n > 0 ? n : 0] = '\0';
  return buf;
}

static void wait_child(pid_t pid) {
  if (waitpid(pid, NULL, 0) < 0) {
    perror("waitpid");
    exit(1);
  }
}

int main(int argc, char *argv[]) {
  if (argc != 2) {
    fprintf(stderr, "uzycie: %s PLIK\n", argv[0]);
    return 1;
  }
  setvbuf(stdout, NULL, _IONBF, 0); /* bez bufora: fork nie zdubluje wydrukow */

  int fd = open(argv[1], O_RDONLY);
  if (fd < 0) {
    perror(argv[1]);
    return 1;
  }
  printf("rodzic: pozycja %ld\n", pos(fd));

  /* Czesc 1: deskryptor odziedziczony po fork wskazuje ten sam otwarty plik. */
  pid_t pid = fork();
  if (pid == 0) {
    const char *s = read4(fd);
    printf("dziecko: przeczytalo '%s', pozycja %ld\n", s, pos(fd));
    close(fd);
    _exit(0);
  }
  wait_child(pid);
  printf("rodzic: pozycja %ld\n", pos(fd));
  const char *s = read4(fd);
  printf("rodzic: przeczytal '%s', pozycja %ld\n", s, pos(fd));

  /* Czesc 2: osobne open() w dziecku daje osobny kursor. */
  pid = fork();
  if (pid == 0) {
    int fd2 = open(argv[1], O_RDONLY);
    const char *s2 = read4(fd2);
    printf("dziecko2: przeczytalo '%s', pozycja %ld\n", s2, pos(fd2));
    _exit(0);
  }
  wait_child(pid);
  printf("rodzic: pozycja %ld\n", pos(fd));
  close(fd);
  return 0;
}
