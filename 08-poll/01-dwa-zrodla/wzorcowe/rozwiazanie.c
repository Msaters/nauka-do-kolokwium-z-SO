/* 8.1 dwa-zrodla: poll na stdin i na kolejce fifo "kanal" */
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

int main(void) {
  /* O_RDWR: sami jestesmy "piszacym", wiec open nie blokuje, a poll nie zglasza
     POLLHUP, gdy ostatni prawdziwy piszacy zamknie kolejke */
  int k = open("kanal", O_RDWR);
  if (k < 0) {
    perror("open kanal");
    return 1;
  }

  struct pollfd p[2] = {
    {.fd = STDIN_FILENO, .events = POLLIN},
    {.fd = k, .events = POLLIN},
  };
  const char *pref[2] = {"[stdin] ", "[kanal] "};
  char buf[4096];

  for (;;) {
    if (poll(p, 2, -1) < 0) {
      if (errno == EINTR)
        continue;
      perror("poll");
      return 1;
    }
    for (int i = 0; i < 2; i++) {
      if (!(p[i].revents & (POLLIN | POLLHUP | POLLERR)))
        continue;
      ssize_t n = read(p[i].fd, buf, sizeof(buf));
      if (n < 0) {
        perror("read");
        return 1;
      }
      if (n == 0) { /* EOF moze przyjsc tylko ze stdin */
        write(STDOUT_FILENO, "koniec\n", 7);
        return 0;
      }
      write(STDOUT_FILENO, pref[i], strlen(pref[i]));
      write(STDOUT_FILENO, buf, n);
    }
  }
}
