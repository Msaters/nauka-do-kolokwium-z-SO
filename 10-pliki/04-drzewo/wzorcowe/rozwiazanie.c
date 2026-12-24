/* 10.4 drzewo: drzewo katalogu jak polecenie tree */
#include <dirent.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static long ndirs, nfiles;

static int bez_kropek(const struct dirent *e) {
  return strcmp(e->d_name, ".") != 0 && strcmp(e->d_name, "..") != 0;
}

/* Wypisuje zawartosc katalogu path; wpisy maja wciecie 2 * depth spacji. */
static void drzewo(const char *path, int depth) {
  struct dirent **lista;
  /* scandir czyta caly katalog, zamyka go i sortuje; alphasort bez setlocale to strcmp */
  int n = scandir(path, &lista, bez_kropek, alphasort);
  if (n < 0)
    return; /* katalogu nie da sie otworzyc: wypisany bez zawartosci */
  for (int i = 0; i < n; i++) {
    char p[PATH_MAX];
    struct stat sb;
    snprintf(p, sizeof(p), "%s/%s", path, lista[i]->d_name);
    printf("%*s%s", 2 * depth, "", lista[i]->d_name);
    int ok = lstat(p, &sb) == 0; /* lstat, a nie stat: nie wchodzimy w dowiazania */
    if (ok && S_ISDIR(sb.st_mode)) {
      printf("/\n");
      ndirs++;
      drzewo(p, depth + 1);
    } else {
      if (ok && S_ISLNK(sb.st_mode)) {
        char cel[PATH_MAX];
        ssize_t k = readlink(p, cel, sizeof(cel) - 1);
        if (k >= 0) {
          cel[k] = '\0'; /* readlink nie dopisuje '\0' */
          printf(" -> %s", cel);
        }
      }
      printf("\n");
      nfiles++;
    }
    free(lista[i]);
  }
  free(lista);
}

int main(int argc, char *argv[]) {
  if (argc != 2) {
    fprintf(stderr, "uzycie: %s KATALOG\n", argv[0]);
    return 1;
  }
  DIR *d = opendir(argv[1]); /* sprawdzenie: katalog, ktory da sie otworzyc */
  if (!d) {
    perror(argv[1]);
    return 1;
  }
  closedir(d);
  printf("%s\n", argv[1]);
  drzewo(argv[1], 1);
  printf("katalogi: %ld, pliki: %ld\n", ndirs, nfiles);
  return 0;
}
