/* P3.2 statystyki: kilka kolejek fifo + sygnaly w jednym poll */
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <sys/signalfd.h>
#include <unistd.h>

#define MAXQ 8

static int nq;
static char **names;
static long cnt[MAXQ];

static void stats(void) {
  char line[1024] = "statystyka:";
  for (int i = 0; i < nq; i++)
    snprintf(line + strlen(line), sizeof(line) - strlen(line), " %s=%ld", names[i], cnt[i]);
  dprintf(STDOUT_FILENO, "%s\n", line); /* jedna linia jednym write */
}

int main(int argc, char **argv) {
  nq = argc - 1;
  names = argv + 1;
  if (nq < 1 || nq > MAXQ) {
    fprintf(stderr, "uzycie: %s KOLEJKA... (1-%d)\n", argv[0], MAXQ);
    return 1;
  }
  sigset_t mask;
  sigemptyset(&mask);
  sigaddset(&mask, SIGUSR1);
  sigaddset(&mask, SIGTERM);
  sigprocmask(SIG_BLOCK, &mask, NULL);

  struct pollfd p[MAXQ + 1];
  for (int i = 0; i < nq; i++) {
    p[i].fd = open(names[i], O_RDWR); /* bez czekania na piszacych i bez POLLHUP */
    if (p[i].fd < 0) {
      perror(names[i]);
      return 1;
    }
    p[i].events = POLLIN;
  }
  p[nq].fd = signalfd(-1, &mask, 0);
  p[nq].events = POLLIN;

  char buf[4096];
  for (;;) {
    if (poll(p, nq + 1, -1) < 0) {
      if (errno == EINTR)
        continue;
      perror("poll");
      return 1;
    }
    for (int i = 0; i < nq; i++) {
      if (!(p[i].revents & POLLIN))
        continue;
      ssize_t n = read(p[i].fd, buf, sizeof(buf));
      for (char *s = buf, *nl; n > 0 && (nl = memchr(s, '\n', buf + n - s)); s = nl + 1) {
        cnt[i]++;
        dprintf(STDOUT_FILENO, "%s: %.*s\n", names[i], (int)(nl - s), s);
      }
    }
    if (p[nq].revents & POLLIN) {
      struct signalfd_siginfo si;
      if (read(p[nq].fd, &si, sizeof(si)) != sizeof(si))
        continue;
      stats();
      if (si.ssi_signo == SIGTERM)
        return 0;
    }
  }
}
