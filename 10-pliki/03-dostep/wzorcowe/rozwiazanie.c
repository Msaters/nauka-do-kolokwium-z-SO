/* 10.3 dostep: my_access z listy 9 -- uprawnienia z metadanych, bez access(2) */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static int in_groups(gid_t g) {
  if (g == getgid())
    return 1;
  int n = getgroups(0, NULL); /* z argumentem 0 zwraca liczbe grup dodatkowych */
  gid_t *gs = malloc((n > 0 ? n : 1) * sizeof(gid_t));
  n = getgroups(n, gs);
  int found = 0;
  for (int i = 0; i < n; i++)
    if (gs[i] == g)
      found = 1;
  free(gs);
  return found;
}

/* mode: suma R_OK (4), W_OK (2), X_OK (1) -- te same wartosci co bity r, w, x */
static int my_access(struct stat *sb, int mode) {
  uid_t uid = getuid();
  if (uid == 0) { /* root: czytac i pisac moze zawsze, wykonywac, gdy ktokolwiek moze */
    if (!(mode & X_OK))
      return 1;
    return S_ISDIR(sb->st_mode) || (sb->st_mode & 0111);
  }
  int shift;
  if (uid == sb->st_uid)
    shift = 6; /* wlasciciel: licza sie tylko bity wlasciciela, nawet gdy grupa ma wiecej */
  else if (in_groups(sb->st_gid))
    shift = 3;
  else
    shift = 0;
  int perm = (sb->st_mode >> shift) & 7;
  return (perm & mode) == mode;
}

int main(int argc, char **argv) {
  if (argc < 3 || strspn(argv[1], "rwx") != strlen(argv[1])) {
    fprintf(stderr, "uzycie: %s r|w|x|rw|... PLIK...\n", argv[0]);
    return 1;
  }
  int mode = 0;
  if (strchr(argv[1], 'r')) mode |= R_OK;
  if (strchr(argv[1], 'w')) mode |= W_OK;
  if (strchr(argv[1], 'x')) mode |= X_OK;

  for (int i = 2; i < argc; i++) {
    struct stat sb;
    if (stat(argv[i], &sb) < 0)
      printf("%s: brak\n", argv[i]);
    else
      printf("%s: %s\n", argv[i], my_access(&sb, mode) ? "tak" : "nie");
  }
  return 0;
}
