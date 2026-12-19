/* Zadanie 4.3 -- readnum z limitem czasu. Rozwiazanie wzorcowe. */
#include <errno.h>
#include <setjmp.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define READ_EOF (-1)
#define READ_BAD (-2)

static sigjmp_buf env;

static void handler(int sig) { siglongjmp(env, sig); }

/* Zwraca 0 i liczbe w *num, numer sygnalu, READ_EOF albo READ_BAD. */
static int readnum(long *num, unsigned timeout) {
  char buf[128];
  int sig = sigsetjmp(env, 1); /* 1 = zapamietaj maske sygnalow */
  if (sig != 0) {
    alarm(0);
    return sig;
  }
  alarm(timeout);
  ssize_t n = read(STDIN_FILENO, buf, sizeof(buf) - 1); /* cala linia naraz */
  alarm(0);
  if (n <= 0)
    return READ_EOF;
  buf[n] = '\0';
  if (buf[n - 1] == '\n')
    buf[n - 1] = '\0';

  char *end;
  errno = 0;
  long v = strtol(buf, &end, 10);
  if (end == buf || *end != '\0' || errno == ERANGE)
    return READ_BAD;
  *num = v;
  return 0;
}

int main(int argc, char *argv[]) {
  char *end;
  long t = argc == 2 ? strtol(argv[1], &end, 10) : 0;
  if (argc != 2 || *end != '\0' || t < 1 || t > 10) {
    fprintf(stderr, "uzycie: %s T (1..10 sekund)\n", argv[0]);
    return 1;
  }
  setvbuf(stdout, NULL, _IONBF, 0);

  struct sigaction sa = {0};
  sa.sa_handler = handler;
  sigaction(SIGALRM, &sa, NULL);
  sigaction(SIGINT, &sa, NULL);

  long sum = 0, num;
  for (;;) {
    int r = readnum(&num, t);
    if (r == 0) {
      sum += num;
      printf("liczba: %ld\n", num);
    } else if (r == SIGALRM) {
      printf("timeout\n");
    } else if (r == SIGINT) {
      printf("przerwano\n");
      break;
    } else if (r == READ_EOF) {
      break;
    } else {
      fprintf(stderr, "niepoprawna liczba\n");
    }
  }
  printf("suma: %ld\n", sum);
  return 0;
}
