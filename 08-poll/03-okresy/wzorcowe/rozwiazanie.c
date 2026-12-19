/* 8.3 okresy: fifo + czasomierz timerfd w jednym poll */
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/timerfd.h>
#include <unistd.h>

int main(int argc, char **argv) {
  if (argc != 2) {
    fprintf(stderr, "uzycie: %s T_MS\n", argv[0]);
    return 1;
  }
  long T = strtol(argv[1], NULL, 10);

  int f = open("liczby", O_RDWR);
  if (f < 0) {
    perror("open liczby");
    return 1;
  }

  /* czasomierz okresowy: pierwszy raz po T ms, potem co T ms */
  int t = timerfd_create(CLOCK_MONOTONIC, 0);
  struct itimerspec its;
  its.it_value.tv_sec = T / 1000;
  its.it_value.tv_nsec = (T % 1000) * 1000000;
  its.it_interval = its.it_value;
  if (t < 0 || timerfd_settime(t, 0, &its, NULL) < 0) {
    perror("timerfd");
    return 1;
  }

  struct pollfd p[2] = {{.fd = f, .events = POLLIN}, {.fd = t, .events = POLLIN}};
  long k = 0, sum = 0;
  int any = 0; /* czy w tym okresie przyszla jakas liczba */
  char buf[4097];

  for (;;) {
    if (poll(p, 2, -1) < 0) {
      if (errno == EINTR)
        continue;
      perror("poll");
      return 1;
    }
    if (p[0].revents & POLLIN) {
      ssize_t n = read(f, buf, sizeof(buf) - 1);
      if (n > 0) {
        buf[n] = '\0';
        char *s = buf, *end;
        for (long x; x = strtol(s, &end, 10), end != s; s = end) {
          if (x == 0) {
            dprintf(STDOUT_FILENO, "koniec\n");
            return 0;
          }
          sum += x;
          any = 1;
        }
      }
    }
    if (p[1].revents & POLLIN) {
      uint64_t exp; /* ile okresow minelo od ostatniego odczytu */
      if (read(t, &exp, sizeof(exp)) != sizeof(exp))
        continue;
      for (; exp > 0; exp--) {
        k++;
        if (any)
          dprintf(STDOUT_FILENO, "okres %ld: suma %ld\n", k, sum);
        else
          dprintf(STDOUT_FILENO, "okres %ld: cisza\n", k);
        any = 0;
        sum = 0;
      }
    }
  }
}
