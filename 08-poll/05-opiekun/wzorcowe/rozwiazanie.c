/* 8.5 opiekun: mala pierwsza pracownia (rury, timerfd, signalfd, poll) */
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/signalfd.h>
#include <sys/timerfd.h>
#include <sys/wait.h>
#include <unistd.h>

static int dfd;          /* plik z danymi */
static off_t dsize, pos; /* rozmiar pliku i miejsce, od ktorego czyta nastepny "read" */

static void command(char *line, int to_child) {
  char buf[4096];
  long n;
  char end;
  if (strcmp(line, "restart") == 0) {
    pos = 0;
  } else if (sscanf(line, "read %ld%c", &n, &end) == 1 && n >= 1 && n <= 4096) {
    for (long k = 0; k < n;) { /* od pos, po koncu pliku od poczatku */
      ssize_t m = pread(dfd, buf + k, n - k < dsize - pos ? n - k : dsize - pos, pos);
      if (m <= 0)
        return;
      k += m;
      pos = (pos + m) % dsize;
    }
    write(to_child, buf, n); /* EPIPE, gdy dziecko juz nie czyta: SIGPIPE ignorujemy */
  } else {
    fprintf(stderr, "nieznane polecenie: '%s'\n", line);
  }
}

int main(int argc, char **argv) {
  if (argc < 4) {
    fprintf(stderr, "uzycie: %s MS PLIK PROGRAM [ARG...]\n", argv[0]);
    return 1;
  }
  long ms = strtol(argv[1], NULL, 10);
  dfd = open(argv[2], O_RDONLY);
  if (dfd < 0 || (dsize = lseek(dfd, 0, SEEK_END)) <= 0) {
    perror(argv[2]);
    return 1;
  }

  /* SIGCHLD blokujemy przed fork, zeby nie zgubic szybkiego konca dziecka */
  sigset_t mask, old;
  sigemptyset(&mask);
  sigaddset(&mask, SIGCHLD);
  sigaddset(&mask, SIGUSR2);
  sigprocmask(SIG_BLOCK, &mask, &old);

  int in[2], out[2], ka[2]; /* in: my -> stdin dziecka, out: stdout dziecka -> my, ka: fd 3 */
  if (pipe(in) || pipe(out) || pipe(ka)) {
    perror("pipe");
    return 1;
  }
  pid_t pid = fork();
  if (pid == 0) {
    close(dfd); /* dfd to fd 3: zamknac PRZED dup2(..., 3), inaczej zamkniemy keep alive */
    dup2(in[0], 0);
    dup2(out[1], 1);
    dup2(ka[1], 3); /* wszystkie konce rur maja numery > 3, bo fd 3 zajal dfd */
    close(in[0]); close(in[1]); close(out[0]); close(out[1]); close(ka[0]); close(ka[1]);
    signal(SIGUSR2, SIG_IGN);           /* SIG_IGN przetrwa exec */
    sigprocmask(SIG_SETMASK, &old, NULL); /* maska tez by przetrwala */
    execvp(argv[3], argv + 3);
    perror(argv[3]);
    _exit(127);
  }
  close(in[0]); close(out[1]); close(ka[1]);
  signal(SIGPIPE, SIG_IGN); /* dopiero w rodzicu, dziecko ma miec domyslna obsluge */

  int sfd = signalfd(-1, &mask, 0);
  int tfd = timerfd_create(CLOCK_MONOTONIC, 0);
  struct itimerspec its = {.it_value = {ms / 1000, (ms % 1000) * 1000000}};
  its.it_interval = its.it_value;
  timerfd_settime(tfd, 0, &its, NULL);

  struct pollfd p[4] = {{out[0], POLLIN, 0}, {ka[0], POLLIN, 0}, {tfd, POLLIN, 0}, {sfd, POLLIN, 0}};
  long ticks = 0, alive = 0;
  int status, dead = 0;
  char line[4200], buf[4096];
  size_t len = 0;

  /* koniec, gdy dziecko pogrzebane i odebralismy wszystko z jego rur */
  while (!dead || p[0].fd >= 0 || p[1].fd >= 0) {
    if (poll(p, 4, -1) < 0) {
      if (errno == EINTR)
        continue;
      perror("poll");
      return 1;
    }
    if (p[0].revents) { /* polecenia, kazde w osobnej linii */
      ssize_t n = read(out[0], line + len, sizeof(line) - 1 - len);
      if (n <= 0) {
        p[0].fd = -1; /* EOF: poll pomija ujemne deskryptory */
      } else {
        len += n;
        char *nl;
        while ((nl = memchr(line, '\n', len))) {
          *nl = '\0';
          command(line, in[1]);
          len -= nl + 1 - line;
          memmove(line, nl + 1, len);
        }
        if (len == sizeof(line) - 1)
          len = 0; /* za dluga linia: wyrzucamy */
      }
    }
    if (p[1].revents) { /* keep alive: kazdy bajt '1' */
      ssize_t n = read(ka[0], buf, sizeof(buf));
      if (n <= 0)
        p[1].fd = -1;
      for (ssize_t i = 0; i < n; i++)
        if (buf[i] == '1') {
          alive++;
          dprintf(STDOUT_FILENO, "Otrzymano Keep alive\n");
        }
    }
    if (p[2].revents) {
      uint64_t e;
      if (read(tfd, &e, sizeof(e)) == sizeof(e) && !dead)
        for (; e > 0; e--, ticks++)
          kill(pid, SIGUSR1);
    }
    if (p[3].revents) {
      struct signalfd_siginfo si;
      if (read(sfd, &si, sizeof(si)) != sizeof(si))
        continue;
      if (si.ssi_signo == SIGUSR2)
        dprintf(STDOUT_FILENO, "|%ld|%ld|\n", ticks, alive);
      else if (si.ssi_signo == SIGCHLD && waitpid(pid, &status, WNOHANG) == pid)
        dead = 1;
    }
  }
  if (WIFEXITED(status))
    printf("Aplikacja testowa zakonczyla dzialanie: exit %d\n", WEXITSTATUS(status));
  else
    printf("Aplikacja testowa zakonczyla dzialanie: signal %d\n", WTERMSIG(status));
  return 2;
}
