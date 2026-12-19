/* Zadanie 7.2 -- mergesort na drzewie procesow i socketpair. Rozwiazanie wzorcowe. */
#include <stdio.h>
#include <stdlib.h>
#include <sys/socket.h>
#include <sys/wait.h>
#include <unistd.h>

static void send_int(int fd, int x) {
  if (write(fd, &x, sizeof(x)) != sizeof(x)) {
    perror("write");
    exit(1);
  }
}

static int recv_int(int fd) {
  int x;
  char *p = (char *)&x;
  size_t got = 0;
  while (got < sizeof(x)) { /* gniazdo strumieniowe: odbior moze przyjsc w kawalkach */
    ssize_t r = read(fd, p + got, sizeof(x) - got);
    if (r <= 0) {
      perror("read");
      exit(1);
    }
    got += r;
  }
  return x;
}

/* Tworzy proces sortujacy; zwraca koniec gniazda rodzica.
 * c1, c2 -- odziedziczone deskryptory, ktore dziecko ma zamknac (-1 = brak). */
static int spawn_sorter(int c1, int c2);

/* Proces sortujacy: dostaje n i n liczb, odsyla je posortowane. Stala pamiec. */
static void sort(int fd) {
  int n = recv_int(fd);
  if (n == 1) {
    send_int(fd, recv_int(fd));
    return;
  }
  int left = spawn_sorter(fd, -1), right = spawn_sorter(fd, left);
  int nl = n / 2, nr = n - n / 2;
  send_int(left, nl);
  send_int(right, nr);
  for (int i = 0; i < n; i++)
    send_int(i < nl ? left : right, recv_int(fd));

  /* Scalanie strumieni: trzymamy w pamieci tylko po jednej liczbie z kazdej strony. */
  int a = recv_int(left), b = recv_int(right);
  while (nl > 0 || nr > 0) {
    if (nr == 0 || (nl > 0 && a <= b)) {
      send_int(fd, a);
      if (--nl > 0)
        a = recv_int(left);
    } else {
      send_int(fd, b);
      if (--nr > 0)
        b = recv_int(right);
    }
  }
  close(left);
  close(right);
  while (wait(NULL) > 0)
    ;
}

static int spawn_sorter(int c1, int c2) {
  int sv[2];
  if (socketpair(AF_UNIX, SOCK_STREAM, 0, sv) < 0) {
    perror("socketpair");
    exit(1);
  }
  pid_t pid = fork();
  if (pid < 0) {
    perror("fork");
    exit(1);
  }
  if (pid == 0) {
    close(sv[0]);
    if (c1 != -1)
      close(c1);
    if (c2 != -1)
      close(c2);
    sort(sv[1]);
    _exit(0);
  }
  close(sv[1]); /* rodzic zostawia sobie tylko swoj koniec */
  return sv[0];
}

int main(void) {
  int n;
  if (scanf("%d", &n) != 1 || n < 0) {
    fprintf(stderr, "zle wejscie\n");
    return 1;
  }
  if (n == 0)
    return 0;
  int fd = spawn_sorter(-1, -1);
  send_int(fd, n);
  for (int i = 0; i < n; i++) {
    int x;
    if (scanf("%d", &x) != 1) {
      fprintf(stderr, "za malo liczb\n");
      return 1;
    }
    send_int(fd, x);
  }
  for (int i = 0; i < n; i++)
    printf("%d\n", recv_int(fd));
  close(fd);
  wait(NULL);
  return 0;
}
