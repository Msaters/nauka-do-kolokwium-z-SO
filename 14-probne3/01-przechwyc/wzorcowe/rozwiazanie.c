/* P3.1 przechwyc: stdout i stderr programu przez dwie rury i poll, linia po linii */
#include <errno.h>
#include <poll.h>
#include <stdio.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

#define MAXLINE 4096

struct stream {
  const char *pref;
  char buf[MAXLINE + 1];
  size_t len;
};

static void emit(struct stream *s, const char *line, size_t n) {
  dprintf(STDOUT_FILENO, "%s%.*s\n", s->pref, (int)n, line);
}

int main(int argc, char **argv) {
  if (argc < 2) {
    fprintf(stderr, "uzycie: %s PROGRAM [ARG...]\n", argv[0]);
    return 1;
  }
  int out[2], err[2];
  pipe(out);
  pipe(err);
  pid_t pid = fork();
  if (pid == 0) {
    dup2(out[1], STDOUT_FILENO);
    dup2(err[1], STDERR_FILENO);
    close(out[0]); close(out[1]); close(err[0]); close(err[1]);
    execvp(argv[1], argv + 1);
    _exit(127); /* stderr to juz rura: komunikat i tak trafilby do nas */
  }
  close(out[1]);
  close(err[1]);

  struct stream st[2] = {{.pref = "out: "}, {.pref = "err: "}};
  struct pollfd p[2] = {{out[0], POLLIN, 0}, {err[0], POLLIN, 0}};
  while (p[0].fd >= 0 || p[1].fd >= 0) {
    if (poll(p, 2, -1) < 0) {
      if (errno == EINTR)
        continue;
      return 1;
    }
    for (int i = 0; i < 2; i++) {
      if (!p[i].revents)
        continue;
      struct stream *s = &st[i];
      ssize_t n = read(p[i].fd, s->buf + s->len, MAXLINE - s->len);
      if (n <= 0) { /* EOF: resztka bez '\n' tez jest linia */
        if (s->len > 0)
          emit(s, s->buf, s->len);
        close(p[i].fd);
        p[i].fd = -1; /* poll pomija ujemne deskryptory */
        continue;
      }
      s->len += n;
      char *start = s->buf, *nl;
      while ((nl = memchr(start, '\n', s->buf + s->len - start))) {
        emit(s, start, nl - start);
        start = nl + 1;
      }
      s->len -= start - s->buf;
      memmove(s->buf, start, s->len);
      if (s->len == MAXLINE) { /* za dluga linia: wypisz to, co jest */
        emit(s, s->buf, s->len);
        s->len = 0;
      }
    }
  }

  int status;
  waitpid(pid, &status, 0);
  if (WIFEXITED(status))
    printf("koniec: kod %d\n", WEXITSTATUS(status));
  else
    printf("koniec: sygnal %d\n", WTERMSIG(status));
  return 0;
}
