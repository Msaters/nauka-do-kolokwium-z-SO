/* Aplikacja testowa do zadania 8.5 (odpowiednik so-driv-test-app z pierwszej pracowni).
 *
 * Uzycie: aplikacja LOG KROK...
 * Na poczatku zapisuje do pliku LOG, w jakim stanie dostala sygnaly i deskryptory,
 * a potem wykonuje kroki po kolei:
 *   r:N      wypisuje na stdout "read N" i czyta ze stdin dokladnie N bajtow (zapisuje je do LOG)
 *   restart  wypisuje "restart"
 *   razem    wypisuje "restart\nread 4\n" jednym write i czyta 4 bajty
 *   zle      wypisuje kilka nieznanych polecen (opiekun ma je pominac)
 *   ka:K     zapisuje K bajtow '1' na deskryptor 3 (keep alive)
 *   usr1:K   czeka, az dostanie lacznie K sygnalow SIGUSR1
 *   spij:MS  spi MS milisekund
 *   epipe:W  zamyka stdin, prosi o dane, czeka 300 ms i konczy sie kodem W
 *   czekaj   czyta stdin do EOF, potem exit(0)
 *   exit:W   konczy sie kodem W
 *   sig:S    zabija sie sygnalem S
 */
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

static volatile sig_atomic_t usr1;
static void on_usr1(int s) { (void)s; usr1++; }

static void msleep(long ms) {
  struct timespec t = {ms / 1000, (ms % 1000) * 1000000};
  while (nanosleep(&t, &t) < 0 && errno == EINTR)
    ;
}

int main(int argc, char **argv) {
  if (argc < 2)
    return 100;

  /* stan odziedziczony po opiekunie -- sprawdzamy, zanim cokolwiek zmienimy */
  sigset_t cur;
  sigprocmask(SIG_BLOCK, NULL, &cur);
  int mask_empty = 1;
  for (int s = 1; s < 32; s++)
    if (sigismember(&cur, s))
      mask_empty = 0;
  struct sigaction old;
  sigaction(SIGUSR2, NULL, &old);
  int usr2_ign = old.sa_handler == SIG_IGN;
  sigaction(SIGPIPE, NULL, &old);
  int pipe_dfl = old.sa_handler == SIG_DFL;

  char fds[256] = "";
  DIR *d = opendir("/proc/self/fd");
  struct dirent *e;
  int nfd = 0, list[64];
  while (d && (e = readdir(d)) && nfd < 64) {
    if (e->d_name[0] == '.' || atoi(e->d_name) == dirfd(d))
      continue;
    list[nfd++] = atoi(e->d_name);
  }
  if (d)
    closedir(d);
  for (int i = 0; i < nfd; i++) /* sortowanie przez wstawianie */
    for (int j = i; j > 0 && list[j - 1] > list[j]; j--) {
      int t = list[j]; list[j] = list[j - 1]; list[j - 1] = t;
    }
  for (int i = 0; i < nfd; i++)
    snprintf(fds + strlen(fds), sizeof(fds) - strlen(fds), "%s%d", i ? " " : "", list[i]);

  struct stat st;
  int fd3 = fstat(3, &st) == 0 && S_ISFIFO(st.st_mode) &&
            (fcntl(3, F_GETFL) & O_ACCMODE) == O_WRONLY;

  struct sigaction sa;
  memset(&sa, 0, sizeof(sa));
  sa.sa_handler = on_usr1;
  sa.sa_flags = SA_RESTART;
  sigaction(SIGUSR1, &sa, NULL);

  int log = open(argv[1], O_WRONLY | O_CREAT | O_TRUNC | O_APPEND, 0644);
  if (log < 0)
    return 101;
  dprintf(log, "pid: %d\n", (int)getpid());
  dprintf(log, "maska: %s\n", mask_empty ? "pusta" : "NIEPUSTA");
  dprintf(log, "SIGUSR2: %s\n", usr2_ign ? "ignorowany" : "NIEIGNOROWANY");
  dprintf(log, "SIGPIPE: %s\n", pipe_dfl ? "domyslny" : "NIEDOMYSLNY");
  dprintf(log, "fd: %s\n", fds);
  dprintf(log, "fd3: %s\n", fd3 ? "rura do zapisu" : "BRAK");

  char buf[8192];
  for (int a = 2; a < argc; a++) {
    char *k = argv[a];
    long n = 0;
    if (sscanf(k, "r:%ld", &n) == 1 || strcmp(k, "razem") == 0) {
      if (n > 0)
        dprintf(1, "read %ld\n", n);
      else {
        write(1, "restart\nread 4\n", 15);
        n = 4;
      }
      long got = 0;
      while (got < n) {
        ssize_t r = read(0, buf + got, n - got);
        if (r <= 0) {
          dprintf(log, "BLAD: zamiast %ld bajtow dostalam %ld\n", n, got);
          return 102;
        }
        got += r;
      }
      write(log, "dane: ", 6);
      write(log, buf, n);
      write(log, "\n", 1);
    } else if (strcmp(k, "restart") == 0) {
      dprintf(1, "restart\n");
    } else if (strcmp(k, "zle") == 0) {
      dprintf(1, "skok 5\n");
      dprintf(1, "czytaj 3\n");
      dprintf(1, "READ 3\n");
    } else if (sscanf(k, "ka:%ld", &n) == 1) {
      memset(buf, '1', n);
      write(3, buf, n);
    } else if (sscanf(k, "usr1:%ld", &n) == 1) {
      sigset_t m, prev;
      sigemptyset(&m);
      sigaddset(&m, SIGUSR1);
      sigprocmask(SIG_BLOCK, &m, &prev);
      while (usr1 < n)
        sigsuspend(&prev);
      sigprocmask(SIG_SETMASK, &prev, NULL);
      dprintf(log, "usr1: %ld\n", n);
    } else if (sscanf(k, "spij:%ld", &n) == 1) {
      msleep(n);
    } else if (sscanf(k, "epipe:%ld", &n) == 1) {
      close(0);
      dprintf(1, "read 10\n");
      msleep(300);
      exit(n);
    } else if (strcmp(k, "czekaj") == 0) {
      while (read(0, buf, sizeof(buf)) != 0)
        ;
      exit(0);
    } else if (sscanf(k, "exit:%ld", &n) == 1) {
      exit(n);
    } else if (sscanf(k, "sig:%ld", &n) == 1) {
      signal(n, SIG_DFL);
      kill(getpid(), n);
      msleep(1000);
    }
  }
  return 0;
}
