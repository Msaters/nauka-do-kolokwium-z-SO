/* 10.2 listdir: zawartosc katalogu w stylu ls -l */
#include <dirent.h>
#include <fcntl.h>
#include <grp.h>
#include <pwd.h>
#include <stdio.h>
#include <sys/stat.h>
#include <sys/sysmacros.h>
#include <unistd.h>

static void mode_str(mode_t m, char s[11]) {
  s[0] = S_ISDIR(m) ? 'd' : S_ISLNK(m) ? 'l' : S_ISCHR(m) ? 'c' : S_ISBLK(m) ? 'b'
       : S_ISFIFO(m) ? 'p' : S_ISSOCK(m) ? 's' : '-';
  const char *rwx = "rwxrwxrwx";
  for (int i = 0; i < 9; i++)
    s[i + 1] = (m & (0400 >> i)) ? rwx[i] : '-';
  /* bity specjalne zajmuja miejsce x: maly znak, gdy x ustawiony, duzy, gdy nie */
  if (m & S_ISUID) s[3] = (m & S_IXUSR) ? 's' : 'S';
  if (m & S_ISGID) s[6] = (m & S_IXGRP) ? 's' : 'S';
  if (m & S_ISVTX) s[9] = (m & S_IXOTH) ? 't' : 'T';
  s[10] = '\0';
}

int main(int argc, char **argv) {
  const char *path = argc > 1 ? argv[1] : ".";
  DIR *d = opendir(path);
  if (!d) {
    perror(path);
    return 1;
  }
  int dfd = dirfd(d);
  struct dirent *e;
  while ((e = readdir(d))) {
    if (e->d_name[0] == '.')
      continue;
    struct stat sb;
    /* wzgledem katalogu, bez podazania za dowiazaniem symbolicznym */
    if (fstatat(dfd, e->d_name, &sb, AT_SYMLINK_NOFOLLOW) < 0) {
      perror(e->d_name);
      continue;
    }
    char m[11];
    mode_str(sb.st_mode, m);
    printf("%s %ld ", m, (long)sb.st_nlink);

    struct passwd *pw = getpwuid(sb.st_uid);
    struct group *gr = getgrgid(sb.st_gid);
    if (pw) printf("%s ", pw->pw_name); else printf("%d ", (int)sb.st_uid);
    if (gr) printf("%s ", gr->gr_name); else printf("%d ", (int)sb.st_gid);

    if (S_ISCHR(sb.st_mode) || S_ISBLK(sb.st_mode))
      printf("%u, %u ", major(sb.st_rdev), minor(sb.st_rdev));
    else
      printf("%lld ", (long long)sb.st_size);
    printf("%s", e->d_name);

    if (S_ISLNK(sb.st_mode)) {
      char target[4096];
      ssize_t n = readlinkat(dfd, e->d_name, target, sizeof(target) - 1);
      if (n >= 0) {
        target[n] = '\0'; /* readlink nie dopisuje '\0' */
        printf(" -> %s", target);
      }
    }
    printf("\n");
  }
  closedir(d);
  return 0;
}
