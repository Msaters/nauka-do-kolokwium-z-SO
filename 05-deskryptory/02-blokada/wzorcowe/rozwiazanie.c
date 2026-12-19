/* Zadanie 5.2 -- blokada plikowa bez TOCTTOU. Rozwiazanie wzorcowe. */
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

static char lockpath[4096];

static void lock(void) {
  int fd;
  /* O_CREAT|O_EXCL: sprawdzenie istnienia i utworzenie to JEDNA atomowa operacja. */
  while ((fd = open(lockpath, O_CREAT | O_EXCL | O_WRONLY, 0644)) < 0) {
    if (errno != EEXIST) {
      perror(lockpath);
      exit(1);
    }
    usleep(100); /* ktos inny trzyma blokade -- sprobuj za chwile */
  }
  close(fd);
}

static void unlock(void) { unlink(lockpath); }

static long read_counter(const char *path) {
  char buf[32] = {0};
  int fd = open(path, O_RDONLY);
  if (fd < 0)
    return 0; /* brak pliku = 0 */
  read(fd, buf, sizeof(buf) - 1);
  close(fd);
  return strtol(buf, NULL, 10);
}

static void write_counter(const char *path, long v) {
  char buf[32];
  int len = snprintf(buf, sizeof(buf), "%ld\n", v);
  int fd = open(path, O_WRONLY | O_CREAT | O_TRUNC, 0644);
  write(fd, buf, len);
  close(fd);
}

int main(int argc, char *argv[]) {
  if (argc != 4) {
    fprintf(stderr, "uzycie: %s LICZNIK K M\n", argv[0]);
    return 1;
  }
  const char *path = argv[1];
  int k = atoi(argv[2]), m = atoi(argv[3]);
  if (k < 1 || k > 32 || m < 1) {
    fprintf(stderr, "zle argumenty\n");
    return 1;
  }
  snprintf(lockpath, sizeof(lockpath), "%s.lock", path);

  for (int i = 0; i < k; i++) {
    if (fork() == 0) {
      for (int j = 0; j < m; j++) {
        lock();
        write_counter(path, read_counter(path) + 1);
        unlock();
      }
      _exit(0);
    }
  }
  while (wait(NULL) > 0)
    ;
  printf("%ld\n", read_counter(path));
  return 0;
}
