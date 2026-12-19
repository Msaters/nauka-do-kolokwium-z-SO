/* 9.2 przerwij: po SIGINT oproznij bufor stdio, ale nie w procedurze obslugi sygnalu */
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <sys/signalfd.h>
#include <unistd.h>

int main(int argc, char **argv) {
  if (argc != 2) {
    fprintf(stderr, "uzycie: %s PLIK\n", argv[0]);
    return 1;
  }
  FILE *f = fopen(argv[1], "w");
  if (!f) {
    perror(argv[1]);
    return 1;
  }
  setvbuf(f, NULL, _IOFBF, 1 << 20);

  /* SIGINT odbieramy jako dane: zablokowany + signalfd. Obsluga dzieje sie w zwyklym
     kodzie, wiec wolno w niej wolac fclose (procedura obslugi sygnalu by nie mogla). */
  sigset_t mask;
  sigemptyset(&mask);
  sigaddset(&mask, SIGINT);
  sigprocmask(SIG_BLOCK, &mask, NULL);
  int sfd = signalfd(-1, &mask, 0);

  struct pollfd p[2] = {{STDIN_FILENO, POLLIN, 0}, {sfd, POLLIN, 0}};
  long n = 0;
  int at_start = 1; /* czy nastepny bajt zaczyna nowa linie */
  char buf[4096];

  for (;;) {
    if (poll(p, 2, -1) < 0) {
      if (errno == EINTR)
        continue;
      perror("poll");
      return 1;
    }
    if (p[1].revents & POLLIN) {
      fclose(f); /* oproznia bufor */
      printf("przerwano, linii: %ld\n", n);
      return 130;
    }
    if (p[0].revents) {
      ssize_t r = read(STDIN_FILENO, buf, sizeof(buf));
      if (r <= 0) {
        fclose(f);
        printf("koniec, linii: %ld\n", n);
        return 0;
      }
      for (ssize_t i = 0; i < r; i++) {
        if (at_start)
          fprintf(f, "%ld: ", ++n);
        fputc(buf[i], f);
        at_start = buf[i] == '\n';
      }
    }
  }
}
