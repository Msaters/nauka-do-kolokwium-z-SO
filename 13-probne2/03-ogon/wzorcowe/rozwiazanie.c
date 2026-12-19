/* P2.3 ogon: tail -n N czytajacy plik od konca przez pread */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <unistd.h>

#define BLK 4096

int main(int argc, char **argv) {
  long n = argc == 3 ? strtol(argv[1], NULL, 10) : 0;
  if (n < 1) {
    fprintf(stderr, "uzycie: %s N PLIK (N >= 1)\n", argv[0]);
    return 1;
  }
  int fd = open(argv[2], O_RDONLY);
  struct stat sb;
  if (fd < 0 || fstat(fd, &sb) < 0) {
    perror(argv[2]);
    return 1;
  }
  off_t end = sb.st_size, scan = end, start = 0;
  char buf[BLK];

  /* '\n' na samym koncu konczy ostatnia linie, a nie zaczyna nowej: pomijamy go */
  if (end > 0 && pread(fd, buf, 1, end - 1) == 1 && buf[0] == '\n')
    scan = end - 1;

  /* idziemy od konca blokami i liczymy znaki nowej linii; N-ty od konca wyznacza poczatek */
  long cnt = 0;
  for (off_t pos = scan; pos > 0 && !start;) {
    size_t chunk = pos < BLK ? pos : BLK;
    pos -= chunk;
    if (pread(fd, buf, chunk, pos) != (ssize_t)chunk) {
      perror("pread");
      return 1;
    }
    for (ssize_t i = chunk - 1; i >= 0; i--)
      if (buf[i] == '\n' && ++cnt == n) {
        start = pos + i + 1;
        break;
      }
  }

  for (off_t off = start; off < end;) { /* wypisanie [start, end) */
    ssize_t r = pread(fd, buf, end - off < BLK ? end - off : BLK, off);
    if (r <= 0)
      break;
    write(STDOUT_FILENO, buf, r);
    off += r;
  }
  close(fd);
  return 0;
}
