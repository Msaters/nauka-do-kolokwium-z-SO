/* Zadanie 0.2 -- sumlines. Rozwiazanie wzorcowe. */
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static long sum = 0;

/* Przetwarza jedna linie (bez '\n', zakonczona NUL-em). */
static void handle_line(char *line) {
  char *end;
  errno = 0;
  long v = strtol(line, &end, 10);
  if (end == line || *end != '\0' || errno == ERANGE) {
    fprintf(stderr, "niepoprawna linia: '%s'\n", line);
    return;
  }
  sum += v;
  /* dprintf pisze od razu do deskryptora -- bez bufora stdio. */
  dprintf(STDOUT_FILENO, "%ld\n", sum);
}

int main(void) {
  char buf[4096];
  size_t len = 0; /* ile bajtow czeka w buforze */

  for (;;) {
    ssize_t n = read(STDIN_FILENO, buf + len, sizeof(buf) - 1 - len);
    if (n < 0) {
      if (errno == EINTR)
        continue;
      perror("read");
      return 1;
    }
    if (n == 0)
      break; /* EOF */
    len += n;

    /* Obsluz wszystkie pelne linie w buforze. */
    char *start = buf, *nl;
    while ((nl = memchr(start, '\n', buf + len - start)) != NULL) {
      *nl = '\0';
      handle_line(start);
      start = nl + 1;
    }
    /* Niedokonczona linia przesuwamy na poczatek bufora. */
    len = buf + len - start;
    memmove(buf, start, len);
    if (len == sizeof(buf) - 1) { /* linia za dluga -- odrzucamy */
      fprintf(stderr, "za dluga linia\n");
      len = 0;
    }
  }

  if (len > 0) { /* ostatnia linia bez '\n' */
    buf[len] = '\0';
    handle_line(buf);
  }
  return 0;
}
