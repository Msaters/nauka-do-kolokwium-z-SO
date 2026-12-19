/* Zadanie 0.3 -- plikbaza. Rozwiazanie wzorcowe. */
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static int fd; /* otwarty PLIK */

/* Parsuje nieujemna liczbe z *s, przesuwa *s za nia. Zwraca -1 przy bledzie. */
static long parse_num(char **s) {
  char *end;
  errno = 0;
  long v = strtol(*s, &end, 10);
  if (end == *s || errno == ERANGE || v < 0)
    return -1;
  *s = end;
  return v;
}

static void write_all(int fd, const char *buf, size_t n) {
  while (n > 0) {
    ssize_t w = write(fd, buf, n);
    if (w < 0) {
      if (errno == EINTR)
        continue;
      perror("write");
      exit(1);
    }
    buf += w;
    n -= w;
  }
}

static void handle_line(char *line) {
  char *p;
  if (strcmp(line, "size") == 0) {
    off_t size = lseek(fd, 0, SEEK_END);
    dprintf(STDOUT_FILENO, "%ld\n", (long)size);
  } else if (strncmp(line, "read ", 5) == 0) {
    p = line + 5;
    long off = parse_num(&p);
    if (off < 0 || *p != ' ')
      goto bad;
    p++;
    long n = parse_num(&p);
    if (n < 1 || n > 4096 || *p != '\0')
      goto bad;
    char buf[4097];
    lseek(fd, off, SEEK_SET);
    ssize_t r = read(fd, buf, n); /* plik zwykly: read zwraca wszystko, co jest */
    if (r < 0)
      r = 0;
    buf[r] = '\n';
    write_all(STDOUT_FILENO, buf, r + 1);
  } else if (strncmp(line, "write ", 6) == 0) {
    p = line + 6;
    long off = parse_num(&p);
    if (off < 0 || *p != ' ' || p[1] == '\0')
      goto bad;
    p++;
    lseek(fd, off, SEEK_SET);
    write_all(fd, p, strlen(p));
    dprintf(STDOUT_FILENO, "ok %zu\n", strlen(p));
  } else if (strncmp(line, "append ", 7) == 0 && line[7] != '\0') {
    p = line + 7;
    lseek(fd, 0, SEEK_END);
    write_all(fd, p, strlen(p));
    dprintf(STDOUT_FILENO, "ok %zu\n", strlen(p));
  } else {
    goto bad;
  }
  return;
bad:
  fprintf(stderr, "niepoprawne polecenie: '%s'\n", line);
}

int main(int argc, char *argv[]) {
  if (argc != 2) {
    fprintf(stderr, "uzycie: %s PLIK\n", argv[0]);
    return 1;
  }
  fd = open(argv[1], O_RDWR | O_CREAT, 0644);
  if (fd < 0) {
    perror(argv[1]);
    return 1;
  }

  char buf[8192];
  size_t len = 0;
  ssize_t n;
  while ((n = read(STDIN_FILENO, buf + len, sizeof(buf) - 1 - len)) != 0) {
    if (n < 0) {
      if (errno == EINTR)
        continue;
      perror("read");
      return 1;
    }
    len += n;
    char *start = buf, *nl;
    while ((nl = memchr(start, '\n', buf + len - start)) != NULL) {
      *nl = '\0';
      handle_line(start);
      start = nl + 1;
    }
    len = buf + len - start;
    memmove(buf, start, len);
    if (len == sizeof(buf) - 1)
      len = 0; /* za dluga linia -- odrzucamy */
  }
  if (len > 0) {
    buf[len] = '\0';
    handle_line(buf);
  }
  close(fd);
  return 0;
}
