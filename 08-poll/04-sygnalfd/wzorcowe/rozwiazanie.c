/* 8.4 sygnalfd: dane ze stdin i sygnaly w jednym poll */
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/signalfd.h>
#include <unistd.h>

int main(void) {
  /* sygnaly blokujemy (nie przyjda asynchronicznie) i odbieramy jak dane z deskryptora */
  sigset_t mask;
  sigemptyset(&mask);
  sigaddset(&mask, SIGUSR1);
  sigaddset(&mask, SIGUSR2);
  sigaddset(&mask, SIGINT);
  sigprocmask(SIG_BLOCK, &mask, NULL);
  int sfd = signalfd(-1, &mask, 0);
  if (sfd < 0) {
    perror("signalfd");
    return 1;
  }

  struct pollfd p[2] = {{.fd = STDIN_FILENO, .events = POLLIN},
                        {.fd = sfd, .events = POLLIN}};
  long cnt = 0, sum = 0;
  char buf[4097];

  for (;;) {
    if (poll(p, 2, -1) < 0) {
      if (errno == EINTR)
        continue;
      perror("poll");
      return 1;
    }
    if (p[0].revents & (POLLIN | POLLHUP)) {
      ssize_t n = read(STDIN_FILENO, buf, sizeof(buf) - 1);
      if (n == 0) {
        dprintf(STDOUT_FILENO, "koniec |%ld|%ld|\n", cnt, sum);
        return 0;
      }
      if (n > 0) {
        buf[n] = '\0';
        char *s = buf, *end;
        for (long x; x = strtol(s, &end, 10), end != s; s = end) {
          cnt++;
          sum += x;
        }
      }
    }
    if (p[1].revents & POLLIN) {
      struct signalfd_siginfo si;
      if (read(sfd, &si, sizeof(si)) != sizeof(si))
        continue;
      if (si.ssi_signo == SIGUSR1) {
        dprintf(STDOUT_FILENO, "|%ld|%ld|\n", cnt, sum);
      } else if (si.ssi_signo == SIGUSR2) {
        cnt = sum = 0;
        dprintf(STDOUT_FILENO, "zerowanie\n");
      } else if (si.ssi_signo == SIGINT) {
        dprintf(STDOUT_FILENO, "przerwano |%ld|%ld|\n", cnt, sum);
        return 1;
      }
    }
  }
}
