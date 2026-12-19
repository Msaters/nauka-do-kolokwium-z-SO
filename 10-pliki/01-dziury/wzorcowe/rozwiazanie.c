/* 10.1 dziury: plik rzadki (lseek za koniec + ftruncate) i st_blocks */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#define BLK 4096

int main(int argc, char **argv) {
  if (argc < 3) {
    fprintf(stderr, "uzycie: %s PLIK N [K...]\n", argv[0]);
    return 1;
  }
  long n = strtol(argv[2], NULL, 10);
  int fd = open(argv[1], O_WRONLY | O_CREAT | O_TRUNC, 0644);
  if (fd < 0) {
    perror(argv[1]);
    return 1;
  }

  char buf[BLK];
  for (int i = 3; i < argc; i++) {
    long k = strtol(argv[i], NULL, 10);
    if (k < 0 || k >= n) {
      fprintf(stderr, "zly numer bloku: %s\n", argv[i]);
      return 1;
    }
    memset(buf, 'A' + k % 26, BLK);
    /* pwrite = lseek + write; to, czego nie zapiszemy, zostaje dziura */
    if (pwrite(fd, buf, BLK, k * BLK) != BLK) {
      perror("pwrite");
      return 1;
    }
  }
  /* lseek za koniec bez zapisu nie wydluza pliku: koncowa dziure robi ftruncate */
  if (ftruncate(fd, n * BLK) < 0) {
    perror("ftruncate");
    return 1;
  }
  fsync(fd); /* zeby st_blocks byl juz ostateczny */

  struct stat sb;
  fstat(fd, &sb);
  printf("rozmiar: %lld B, zajete: %lld B\n", (long long)sb.st_size,
         (long long)sb.st_blocks * 512); /* st_blocks liczy w jednostkach 512 B */
  close(fd);
  return 0;
}
