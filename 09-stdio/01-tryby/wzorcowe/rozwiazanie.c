/* 9.1 tryby: setvbuf i bufor stdio przy fork */
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

static char buf[4096]; /* bufor musi zyc do konca programu: nie zmienna lokalna w if */

int main(int argc, char **argv) {
  /* setvbuf trzeba wywolac przed pierwsza operacja na strumieniu */
  if (argc == 2 && strcmp(argv[1], "brak") == 0)
    setvbuf(stdout, NULL, _IONBF, 0);
  else if (argc == 2 && strcmp(argv[1], "linie") == 0)
    setvbuf(stdout, buf, _IOLBF, sizeof(buf));
  else if (argc == 2 && strcmp(argv[1], "pelne") == 0)
    setvbuf(stdout, buf, _IOFBF, sizeof(buf));
  else {
    fprintf(stderr, "uzycie: %s brak|linie|pelne\n", argv[0]);
    return 1;
  }

  long n = 0;
  int c;
  while ((c = getchar()) != EOF) {
    n++;
    putchar(toupper(c));
  }

  fflush(stdout); /* inaczej dziecko odziedziczy niewypisana zawartosc bufora */
  pid_t pid = fork();
  if (pid < 0) {
    perror("fork");
    return 1;
  }
  if (pid == 0) {
    printf("dziecko: %ld\n", n);
    exit(0); /* exit oproznia bufory dziecka */
  }
  waitpid(pid, NULL, 0);
  printf("rodzic: koniec\n");
  return 0;
}
