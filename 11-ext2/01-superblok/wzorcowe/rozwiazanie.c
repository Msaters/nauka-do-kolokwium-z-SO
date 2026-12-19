/* 11.1 superblok: superblok i deskryptory grup ext2 czytane przez pread */
#include <fcntl.h>
#include <stdio.h>
#include <unistd.h>
#include "ext2.h"

int main(int argc, char **argv) {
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
  /* grupy pokrywaja bloki od s_first_data_block do konca: dzielenie z zaokragleniem w gore */
  unsigned ngroups = (sb.s_blocks_count - sb.s_first_data_block + sb.s_blocks_per_group - 1) /
                     sb.s_blocks_per_group;

  printf("etykieta: %.16s\n", sb.s_volume_name); /* nie musi konczyc sie '\0' */
  printf("rozmiar bloku: %u\n", bsize);
  printf("bloki: %u, wolne: %u\n", sb.s_blocks_count, sb.s_free_blocks_count);
  printf("i-wezly: %u, wolne: %u\n", sb.s_inodes_count, sb.s_free_inodes_count);
  printf("grupy: %u\n", ngroups);

  /* tablica deskryptorow: blok zaraz po bloku z superblokiem */
  off_t gdt = (off_t)(sb.s_first_data_block + 1) * bsize;
  for (unsigned g = 0; g < ngroups; g++) {
    ext2_group_t gd;
    if (pread(fd, &gd, sizeof(gd), gdt + g * sizeof(gd)) != sizeof(gd)) {
      perror("pread");
      return 1;
    }
    printf("grupa %u: bitmapa blokow %u, bitmapa i-wezlow %u, tablica i-wezlow %u, "
           "wolne bloki %u, wolne i-wezly %u\n",
           g, gd.bg_block_bitmap, gd.bg_inode_bitmap, gd.bg_inode_table,
           gd.bg_free_blocks_count, gd.bg_free_inodes_count);
  }
  close(fd);
  return 0;
}
