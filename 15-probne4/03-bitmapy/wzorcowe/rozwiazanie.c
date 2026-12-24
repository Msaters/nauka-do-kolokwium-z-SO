/* P4.3 bitmapy: zajetosc grup ext2 policzona z bitmap blokow i i-wezlow */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include "ext2.h"

/* Liczba jedynek wsrod pierwszych n bitow bitmapy: bit k to bit k % 8 bajtu k / 8. */
static unsigned zajete(const unsigned char *bm, unsigned n) {
  unsigned z = 0;
  for (unsigned k = 0; k < n; k++)
    z += (bm[k / 8] >> (k % 8)) & 1;
  return z;
}

int main(int argc, char *argv[]) {
  if (argc != 2) {
    fprintf(stderr, "uzycie: %s OBRAZ\n", argv[0]);
    return 1;
  }
  int fd = open(argv[1], O_RDONLY);
  if (fd < 0) {
    perror(argv[1]);
    return 1;
  }
  ext2_super_t sb;
  if (pread(fd, &sb, sizeof(sb), EXT2_SB_OFFSET) != sizeof(sb) || sb.s_magic != EXT2_MAGIC) {
    fprintf(stderr, "%s: to nie jest ext2\n", argv[1]);
    return 1;
  }
  unsigned bsize = 1024u << sb.s_log_block_size;
  unsigned bpg = sb.s_blocks_per_group, ipg = sb.s_inodes_per_group;
  unsigned nblk = sb.s_blocks_count - sb.s_first_data_block; /* bloki nalezace do grup */
  unsigned ngroups = (nblk + bpg - 1) / bpg;
  off_t gdt = (off_t)(sb.s_first_data_block + 1) * bsize;
  unsigned char *bm = malloc(bsize);
  unsigned zb = 0, zi = 0;

  for (unsigned g = 0; g < ngroups; g++) {
    ext2_group_t gd;
    /* ostatnia grupa moze byc krotsza: reszta jej bitmapy to wypelnienie */
    unsigned nb = (g == ngroups - 1) ? nblk - g * bpg : bpg;
    if (pread(fd, &gd, sizeof(gd), gdt + g * sizeof(gd)) != sizeof(gd) ||
        pread(fd, bm, bsize, (off_t)gd.bg_block_bitmap * bsize) != bsize) {
      perror("pread");
      return 1;
    }
    unsigned b = zajete(bm, nb);
    if (pread(fd, bm, bsize, (off_t)gd.bg_inode_bitmap * bsize) != bsize) {
      perror("pread");
      return 1;
    }
    unsigned i = zajete(bm, ipg);
    int zgodne = nb - b == gd.bg_free_blocks_count && ipg - i == gd.bg_free_inodes_count;
    printf("grupa %u: bloki %u/%u, i-wezly %u/%u%s\n", g, b, nb, i, ipg, zgodne ? "" : " niezgodne");
    zb += b;
    zi += i;
  }
  printf("razem: bloki %u/%u, i-wezly %u/%u\n", zb, nblk, zi, ipg * ngroups);
  return 0;
}
