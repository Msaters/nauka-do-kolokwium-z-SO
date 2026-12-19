/* 8.2 suma-fifo: zadanie z przykladowego kolokwium */
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

int main(void) {
  const char *names[3] = {"1.txt", "2.txt", "3.txt"};
  struct pollfd p[3];

  for (int i = 0; i < 3; i++) {
    /* O_RDWR: open nie czeka na piszacego, a po jego odejsciu nie ma POLLHUP */
    p[i].fd = open(names[i], O_RDWR);
    if (p[i].fd < 0) {
      perror(names[i]);
      return 1;
    }
    p[i].events = POLLIN;
  }

  long sum = 0;
  char buf[4097];
  for (;;) {
    if (poll(p, 3, -1) < 0) {
      if (errno == EINTR)
        continue;
      perror("poll");
      return 1;
    }
    for (int i = 0; i < 3; i++) {
      if (!(p[i].revents & POLLIN))
        continue;
      ssize_t n = read(p[i].fd, buf, sizeof(buf) - 1);
      if (n <= 0)
        continue;
      buf[n] = '\0';
      /* jednym odczytem moze przyjsc kilka liczb: strtol po kolei */
      char *s = buf, *end;
      for (;;) {
        long x = strtol(s, &end, 10);
        if (end == s)
          break;
        sum += x;
        dprintf(STDOUT_FILENO, "%ld\n", sum); /* bez bufora stdio */
        s = end;
      }
    }
  }
}
