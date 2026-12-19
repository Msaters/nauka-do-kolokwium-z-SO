/* Zadanie 7.1 -- echo przez socketpair. Rozwiazanie wzorcowe. */
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/socket.h>
#include <sys/wait.h>
#include <unistd.h>

static void write_all(int fd, const char *buf, size_t n) {
  while (n > 0) {
    ssize_t w = write(fd, buf, n);
    if (w < 0) {
      perror("write");
      exit(1);
    }
    buf += w;
    n -= w;
  }
}

static void child(int sock) {
  char buf[4096];
  ssize_t n;
  long total = 0;
  while ((n = read(sock, buf, sizeof(buf))) > 0) {
    for (ssize_t i = 0; i < n; i++)
      buf[i] = toupper((unsigned char)buf[i]);
    write_all(sock, buf, n);
    total += n;
  }
  /* EOF: rodzic zrobil shutdown(SHUT_WR), ale nadal moze czytac. */
  dprintf(sock, "dziecko: przetworzono %ld bajtow\n", total);
  close(sock);
  _exit(0);
}

int main(void) {
  int sv[2];
  if (socketpair(AF_UNIX, SOCK_STREAM, 0, sv) < 0) {
    perror("socketpair");
    return 1;
  }
  pid_t pid = fork();
  if (pid == 0) {
    close(sv[0]);
    child(sv[1]);
  }
  close(sv[1]);
  int sock = sv[0];

  char buf[4096];
  ssize_t n;
  while ((n = read(STDIN_FILENO, buf, sizeof(buf))) > 0) {
    write_all(sock, buf, n);
    /* Dziecko odsyla dokladnie tyle bajtow, ile dostalo -- odbieramy je wszystkie. */
    for (ssize_t got = 0; got < n;) {
      ssize_t r = read(sock, buf, n - got);
      if (r <= 0) {
        perror("read");
        return 1;
      }
      write_all(STDOUT_FILENO, buf, r);
      got += r;
    }
  }
  shutdown(sock, SHUT_WR); /* "koniec danych" bez zamykania kierunku do nas */
  while ((n = read(sock, buf, sizeof(buf))) > 0)
    write_all(STDOUT_FILENO, buf, n);
  close(sock);
  waitpid(pid, NULL, 0);
  return 0;
}
