/* P1.2 stoper: timerfd + signalfd, pauza przez wylaczenie czasomierza */
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/signalfd.h>
#include <sys/timerfd.h>
#include <unistd.h>

static void arm(int t, long ms) { /* ms == 0 wylacza czasomierz */
  struct itimerspec its = {{ms / 1000, ms % 1000 * 1000000}, {ms / 1000, ms % 1000 * 1000000}};
  timerfd_settime(t, 0, &its, NULL); /* zeruje tez licznik niezczytanych okresow */
}

int main(int argc, char **argv) {
  if (argc != 2) {
    fprintf(stderr, "uzycie: %s T_MS\n", argv[0]);
    return 1;
  }
  long T = strtol(argv[1], NULL, 10);

  sigset_t mask;
  sigemptyset(&mask);
  sigaddset(&mask, SIGUSR1);
  sigaddset(&mask, SIGINT);
  sigprocmask(SIG_BLOCK, &mask, NULL);
  int sfd = signalfd(-1, &mask, 0);
  int tfd = timerfd_create(CLOCK_MONOTONIC, 0);
  arm(tfd, T);

  struct pollfd p[2] = {{tfd, POLLIN, 0}, {sfd, POLLIN, 0}};
  long k = 0;
  int paused = 0;
  for (;;) {
    if (poll(p, 2, -1) < 0) {
      if (errno == EINTR)
        continue;
      perror("poll");
      return 1;
    }
    if (p[0].revents & POLLIN) {
      uint64_t e;
      if (read(tfd, &e, sizeof(e)) == sizeof(e))
        while (e-- > 0)
          dprintf(STDOUT_FILENO, "tik %ld\n", ++k);
    }
    if (p[1].revents & POLLIN) {
      struct signalfd_siginfo si;
      if (read(sfd, &si, sizeof(si)) != sizeof(si))
        continue;
      if (si.ssi_signo == SIGINT) {
        dprintf(STDOUT_FILENO, "koniec po %ld tikach\n", k);
        return 0;
      }
      paused = !paused;
      arm(tfd, paused ? 0 : T); /* wznowienie: pelne T od teraz */
      dprintf(STDOUT_FILENO, paused ? "pauza\n" : "wznowienie\n");
    }
  }
}
