/* P4.2 limit czasu: polecenia uruchamiane rownolegle, kazde z limitem czasu */
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/signalfd.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static struct { pid_t pid; int nr; long koniec; int zabity; } dz[16]; /* dzialajace polecenia */
static int ndz, nr;
static sigset_t maska;

static long teraz(void) {
  struct timespec t;
  clock_gettime(CLOCK_MONOTONIC, &t);
  return t.tv_sec * 1000L + t.tv_nsec / 1000000;
}

/* Uruchamia polecenie z linii (pusta linia: nic). */
static void uruchom(char *linia, long T) {
  char *arg[16];
  int c = 0;
  for (char *w = strtok(linia, " "); w && c < 15; w = strtok(NULL, " "))
    arg[c++] = w;
  if (c == 0)
    return;
  arg[c] = NULL;
  pid_t p = fork();
  if (p == 0) {
    sigprocmask(SIG_UNBLOCK, &maska, NULL); /* maska przechodzi przez exec */
    execvp(arg[0], arg);
    _exit(127);
  }
  dz[ndz].pid = p, dz[ndz].nr = ++nr, dz[ndz].koniec = teraz() + T, dz[ndz].zabity = 0;
  ndz++;
}

int main(int argc, char *argv[]) {
  if (argc != 3) {
    fprintf(stderr, "uzycie: %s K T\n", argv[0]);
    return 1;
  }
  int K = atoi(argv[1]);
  long T = atol(argv[2]);
  sigemptyset(&maska);
  sigaddset(&maska, SIGCHLD);
  sigprocmask(SIG_BLOCK, &maska, NULL); /* SIGCHLD tylko przez signalfd */
  int sfd = signalfd(-1, &maska, 0);

  char buf[4096];
  size_t len = 0;
  int eof = 0;
  for (;;) {
    char *nl;
    while (ndz < K && (nl = memchr(buf, '\n', len))) { /* pelne linie, gdy jest miejsce */
      *nl = '\0';
      size_t zuzyte = nl - buf + 1;
      uruchom(buf, T);
      memmove(buf, buf + zuzyte, len - zuzyte);
      len -= zuzyte;
    }
    if (eof && len > 0 && ndz < K) { /* ostatnia linia bez '\n' */
      buf[len] = '\0';
      len = 0;
      uruchom(buf, T);
    }
    if (eof && len == 0 && ndz == 0)
      break;

    int czytaj = !eof && ndz < K; /* przy pelnym limicie nie czytamy dalej */
    struct pollfd pf[2] = {{sfd, POLLIN, 0}, {STDIN_FILENO, POLLIN, 0}};
    long t = teraz(), limit = -1;
    for (int i = 0; i < ndz; i++)
      if (!dz[i].zabity && (limit < 0 || dz[i].koniec - t < limit))
        limit = dz[i].koniec - t > 0 ? dz[i].koniec - t : 0;
    if (poll(pf, czytaj ? 2 : 1, (int)limit) < 0 && errno != EINTR)
      return 1;

    t = teraz();
    for (int i = 0; i < ndz; i++)
      if (!dz[i].zabity && dz[i].koniec <= t) {
        kill(dz[i].pid, SIGKILL);
        dz[i].zabity = 1;
      }
    if (pf[0].revents & POLLIN) {
      struct signalfd_siginfo si;
      read(sfd, &si, sizeof(si));
      int st;
      pid_t p;
      while ((p = waitpid(-1, &st, WNOHANG)) > 0) /* kilka SIGCHLD moze sie skleic w jeden */
        for (int i = 0; i < ndz; i++)
          if (dz[i].pid == p) {
            if (dz[i].zabity)
              dprintf(STDOUT_FILENO, "[%d] limit czasu\n", dz[i].nr);
            else if (WIFEXITED(st))
              dprintf(STDOUT_FILENO, "[%d] exit %d\n", dz[i].nr, WEXITSTATUS(st));
            else
              dprintf(STDOUT_FILENO, "[%d] signal %d\n", dz[i].nr, WTERMSIG(st));
            dz[i] = dz[--ndz];
            break;
          }
    }
    if (czytaj && (pf[1].revents & (POLLIN | POLLHUP))) {
      ssize_t n = read(STDIN_FILENO, buf + len, sizeof(buf) - 1 - len);
      if (n <= 0)
        eof = 1;
      else
        len += n;
    }
  }
  return 0;
}
