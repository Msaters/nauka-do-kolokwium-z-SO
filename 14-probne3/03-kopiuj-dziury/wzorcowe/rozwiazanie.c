/* P3.3 kopiuj-dziury: kopia, w ktorej bloki samych zer zostaja dziurami */
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#define BLK 4096

int main(int argc, char **argv) {
  if (argc != 3) {
    fprintf(stderr, "uzycie: %s ZRODLO CEL\n", argv[0]);
    return 1;
  }
  int in = open(argv[1], O_RDONLY);
  struct stat sb;
  if (in < 0 || fstat(in, &sb) < 0 || !S_ISREG(sb.st_mode)) {
    fprintf(stderr, "%s: zly plik zrodlowy\n", argv[1]);
    return 1;
  }
  int out = open(argv[2], O_WRONLY | O_CREAT | O_TRUNC, sb.st_mode & 07777);
  if (out < 0) {
    perror(argv[2]);
    return 1;
  }
  fchmod(out, sb.st_mode & 07777); /* gdy CEL juz istnial albo umask obcial prawa */

  static const char zero[BLK];
  char buf[BLK];
  off_t off = 0;
  ssize_t n;
  while ((n = pread(in, buf, BLK, off)) > 0) {
    /* blok zer pomijamy: nastepny pwrite zostawi w tym miejscu dziure */
    if (memcmp(buf, zero, n) != 0 && pwrite(out, buf, n, off) != n) {
      perror("pwrite");
      return 1;
    }
    off += n;
  }
  /* zera na samym koncu: rozmiar ustawia ftruncate */
  if (n < 0 || ftruncate(out, off) < 0) {
    perror("kopiowanie");
    return 1;
  }
  close(in);
  close(out);
  return 0;
}
