/* P1.3 rozmiary: rekurencyjne sumy rozmiarow plikow (jak du, ale z st_size) */
#include <dirent.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>

/* zwraca sume rozmiarow plikow zwyklych w poddrzewie path; wypisuje ja dla kazdego katalogu */
static long long walk(const char *path) {
  DIR *d = opendir(path);
  if (!d) {
    perror(path);
    return 0;
  }
  long long sum = 0;
  struct dirent *e;
  while ((e = readdir(d))) {
    if (strcmp(e->d_name, ".") == 0 || strcmp(e->d_name, "..") == 0)
      continue;
    char sub[4096];
    snprintf(sub, sizeof(sub), "%s/%s", path, e->d_name);
    struct stat sb;
    if (lstat(sub, &sb) < 0) /* lstat: dowiazanie opisuje samo siebie, nie cel */
      continue;
    if (S_ISREG(sb.st_mode))
      sum += sb.st_size;
    else if (S_ISDIR(sb.st_mode))
      sum += walk(sub);
  }
  closedir(d);
  printf("%lld %s\n", sum, path);
  return sum;
}

int main(int argc, char **argv) {
  if (argc != 2) {
    fprintf(stderr, "uzycie: %s KATALOG\n", argv[0]);
    return 1;
  }
  struct stat sb;
  if (lstat(argv[1], &sb) < 0 || !S_ISDIR(sb.st_mode)) {
    fprintf(stderr, "%s: to nie katalog\n", argv[1]);
    return 1;
  }
  walk(argv[1]);
  return 0;
}
