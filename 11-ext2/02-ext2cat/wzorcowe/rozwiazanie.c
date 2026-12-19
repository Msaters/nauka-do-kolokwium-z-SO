/* 11.2 ext2cat: sciezka -> i-wezel -> bloki danych (bezposrednie i posrednie), przez pread */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
#include "ext2.h"

static int fd;
static ext2_super_t sb;
static uint32_t bsize, ppb; /* rozmiar bloku, adresow w bloku posrednim */
static off_t gdt;           /* polozenie tablicy deskryptorow grup */

static int read_inode(uint32_t ino, ext2_inode_t *in) {
  uint32_t g = (ino - 1) / sb.s_inodes_per_group, i = (ino - 1) % sb.s_inodes_per_group;
  ext2_group_t gd;
  if (pread(fd, &gd, sizeof(gd), gdt + g * sizeof(gd)) != sizeof(gd))
    return 0;
  off_t off = (off_t)gd.bg_inode_table * bsize + (off_t)i * sb.s_inode_size;
  return pread(fd, in, sizeof(*in), off) == sizeof(*in);
}

/* i-ty adres z bloku posredniego blk (0 = dziura, wtedy wszystko pod nim to dziury) */
static uint32_t ind(uint32_t blk, uint32_t i) {
  uint32_t a = 0;
  if (blk != 0)
    pread(fd, &a, sizeof(a), (off_t)blk * bsize + (off_t)i * sizeof(a));
  return a;
}

/* numer bloku dyskowego dla n-tego bloku pliku */
static uint32_t blkaddr(ext2_inode_t *in, uint32_t n) {
  if (n < EXT2_NDIR)
    return in->i_block[n];
  n -= EXT2_NDIR;
  if (n < ppb)
    return ind(in->i_block[12], n);
  n -= ppb;
  if (n < ppb * ppb)
    return ind(ind(in->i_block[13], n / ppb), n % ppb);
  n -= ppb * ppb;
  return ind(ind(ind(in->i_block[14], n / (ppb * ppb)), n / ppb % ppb), n % ppb);
}

static void read_fblock(ext2_inode_t *in, uint32_t n, char *buf) {
  uint32_t a = blkaddr(in, n);
  if (a == 0 || pread(fd, buf, bsize, (off_t)a * bsize) != (ssize_t)bsize)
    memset(buf, 0, bsize); /* dziura: same zera */
}

/* przechodzi po wpisach katalogu; dla kazdego zywego wpisu wola f, konczy, gdy f zwroci != 0 */
static uint32_t each_entry(ext2_inode_t *dir, uint32_t (*f)(ext2_dirent_t *, const char *),
                           const char *arg) {
  char *buf = malloc(bsize);
  for (uint32_t n = 0; (off_t)n * bsize < dir->i_size; n++) {
    read_fblock(dir, n, buf);
    for (uint32_t off = 0; off + 8 <= bsize;) {
      ext2_dirent_t *d = (ext2_dirent_t *)(buf + off);
      if (d->rec_len < 8)
        break; /* uszkodzony wpis: nie zapetlaj sie */
      uint32_t r = d->inode ? f(d, arg) : 0;
      if (r) {
        free(buf);
        return r;
      }
      off += d->rec_len;
    }
  }
  free(buf);
  return 0;
}

static uint32_t match(ext2_dirent_t *d, const char *name) {
  return d->name_len == strlen(name) && memcmp(d->name, name, d->name_len) == 0 ? d->inode : 0;
}

static uint32_t print(ext2_dirent_t *d, const char *unused) {
  (void)unused;
  printf("%u %.*s\n", d->inode, d->name_len, d->name);
  return 0;
}

int main(int argc, char **argv) {
  if (argc != 3 || argv[2][0] != '/') {
    fprintf(stderr, "uzycie: %s OBRAZ /SCIEZKA\n", argv[0]);
    return 1;
  }
  if ((fd = open(argv[1], O_RDONLY)) < 0 ||
      pread(fd, &sb, sizeof(sb), EXT2_SB_OFFSET) != sizeof(sb) || sb.s_magic != EXT2_MAGIC) {
    fprintf(stderr, "%s: to nie jest ext2\n", argv[1]);
    return 1;
  }
  bsize = 1024u << sb.s_log_block_size;
  ppb = bsize / sizeof(uint32_t);
  gdt = (off_t)(sb.s_first_data_block + 1) * bsize;

  /* tlumaczenie sciezki: od korzenia, skladowa po skladowej */
  uint32_t ino = EXT2_ROOT_INO;
  ext2_inode_t in;
  char *path = argv[2];
  for (char *name = strtok(path, "/"); name; name = strtok(NULL, "/")) {
    if (!read_inode(ino, &in) || !S_ISDIR(in.i_mode) || !(ino = each_entry(&in, match, name))) {
      fprintf(stderr, "nie ma: %s\n", name);
      return 1;
    }
  }
  if (!read_inode(ino, &in))
    return 1;

  if (S_ISDIR(in.i_mode)) {
    each_entry(&in, print, NULL);
  } else if (S_ISLNK(in.i_mode)) {
    if (in.i_size < EXT2_FAST_SYMLINK_MAX) /* szybkie: cel w samym i-wezle */
      printf("-> %.*s\n", (int)in.i_size, (char *)in.i_block);
    else {
      char *buf = malloc(bsize);
      read_fblock(&in, 0, buf);
      printf("-> %.*s\n", (int)in.i_size, buf);
      free(buf);
    }
  } else {
    char *buf = malloc(bsize);
    fflush(stdout);
    for (uint32_t n = 0; (off_t)n * bsize < in.i_size; n++) {
      off_t left = in.i_size - (off_t)n * bsize;
      read_fblock(&in, n, buf);
      write(STDOUT_FILENO, buf, left < bsize ? left : bsize);
    }
    free(buf);
  }
  return 0;
}
