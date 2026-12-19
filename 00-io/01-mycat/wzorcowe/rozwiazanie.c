/* Zadanie 0.1 -- mycat. Rozwiazanie wzorcowe. */
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

/* write(2) moze zapisac mniej bajtow niz prosilismy -- dopisujemy w petli. */
static int write_all(int fd, const char *buf, size_t n) {
  while (n > 0) {
    ssize_t w = write(fd, buf, n);
    if (w < 0) {
      if (errno == EINTR)
        continue;
      return -1;
    }
    buf += w;
    n -= w;
  }
  return 0;
}

/* Kopiuje caly deskryptor fd na stdout. Zwraca 0 albo -1 przy bledzie. */
static int copy_fd(int fd) {
  char buf[4096];
  ssize_t n;
  while ((n = read(fd, buf, sizeof(buf))) != 0) {
    if (n < 0) {
      if (errno == EINTR)
        continue;
      return -1;
    }
    if (write_all(STDOUT_FILENO, buf, n) < 0)
      return -1;
  }
  return 0;
}

int main(int argc, char *argv[]) {
  if (argc == 1) {
    if (copy_fd(STDIN_FILENO) < 0) {
      perror("stdin");
      return 1;
    }
    return 0;
  }

  int status = 0;
  for (int i = 1; i < argc; i++) {
    int fd = open(argv[i], O_RDONLY);
    if (fd < 0) {
      perror(argv[i]);
      status = 1;
      continue;
    }
    if (copy_fd(fd) < 0) {
      perror(argv[i]); /* np. EISDIR dla katalogu */
      status = 1;
    }
    close(fd);
  }
  return status;
}
