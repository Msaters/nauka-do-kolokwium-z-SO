/* P4.1 ping-pong: dwa procesy podaja sobie liczbe przez gniazdo */
#include <stdio.h>
#include <stdlib.h>
#include <sys/socket.h>
#include <sys/wait.h>
#include <unistd.h>

static long n;

/* Gracz: czyta liczby z gniazda s, wypisuje je i odsyla nastepne. */
static void graj(int s, char nazwa, int zaczyna) {
  long k = 1;
  if (zaczyna && write(s, &k, sizeof(k)) != sizeof(k))
    _exit(1);
  /* read zwraca 0, gdy druga strona zamknela polaczenie */
  while (read(s, &k, sizeof(k)) == sizeof(k)) {
    dprintf(STDOUT_FILENO, "%c: %ld\n", nazwa, k); /* od razu, bez bufora stdio */
    if (k == n)
      break;
    k++;
    if (write(s, &k, sizeof(k)) != sizeof(k))
      break;
  }
  close(s);
  _exit(0);
}

int main(int argc, char *argv[]) {
  if (argc != 2) {
    fprintf(stderr, "uzycie: %s N\n", argv[0]);
    return 1;
  }
  n = strtol(argv[1], NULL, 10);

  int sv[2];
  if (socketpair(AF_UNIX, SOCK_STREAM, 0, sv) < 0) {
    perror("socketpair");
    return 1;
  }
  pid_t a = fork();
  if (a == 0) {
    close(sv[1]); /* A trzyma tylko swoj koniec */
    graj(sv[0], 'A', 1);
  }
  pid_t b = fork();
  if (b == 0) {
    close(sv[0]);
    graj(sv[1], 'B', 0);
  }
  /* Rodzic nie gra: bez tego drugi gracz nigdy nie zobaczy konca polaczenia. */
  close(sv[0]);
  close(sv[1]);
  waitpid(a, NULL, 0);
  waitpid(b, NULL, 0);
  printf("koniec\n");
  return 0;
}
