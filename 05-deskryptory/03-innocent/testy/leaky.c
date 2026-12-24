/* leaky -- kopia dla testow (nie zmieniaj): bez -DNAPRAWIONY wycieka mypasswd.
 * Uzycie: ./leaky SCIEZKA_DO_INNOCENT
 * Otwiera "mypasswd" pod losowym numerem deskryptora i "notatki.txt" pod numerem 50,
 * czyta poczatek mypasswd, po czym uruchamia program uzytkownika.
 * Kompilacja z -DNAPRAWIONY ustawia FD_CLOEXEC na mypasswd (wersja naprawiona). */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

int main(int argc, char *argv[]) {
  if (argc != 2) {
    fprintf(stderr, "uzycie: %s INNOCENT\n", argv[0]);
    return 1;
  }
  srand(getpid());
  int secret = 100 + rand() % 800;

  int fd = open("mypasswd", O_RDONLY);
  if (fd < 0 || dup2(fd, secret) < 0) {
    perror("mypasswd");
    return 1;
  }
  close(fd);
  char buf[8];
  read(secret, buf, sizeof(buf)); /* przesuwa kursor: plik nie jest juz na poczatku */

  fd = open("notatki.txt", O_RDWR);
  if (fd < 0 || dup2(fd, 50) < 0) {
    perror("notatki.txt");
    return 1;
  }
  close(fd);

#ifdef NAPRAWIONY
  fcntl(secret, F_SETFD, FD_CLOEXEC);
#endif

  execl(argv[1], argv[1], (char *)NULL);
  perror(argv[1]);
  return 1;
}
