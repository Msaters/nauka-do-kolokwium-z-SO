/* Zadanie 5.3 -- innocent: wyciek deskryptorow przez execve. Rozwiazanie wzorcowe. */
#include <dirent.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <unistd.h>

int main(void) {
  setvbuf(stdout, NULL, _IONBF, 0);

  DIR *dir = opendir("/proc/self/fd");
  if (dir == NULL) {
    perror("opendir");
    return 1;
  }
  int dir_fd = dirfd(dir); /* deskryptor samego katalogu -- pomijamy */

  struct dirent *de;
  while ((de = readdir(dir)) != NULL) {
    if (de->d_name[0] == '.')
      continue; /* "." i ".." */
    int fd = atoi(de->d_name);
    if (fd <= 2 || fd == dir_fd)
      continue;

    struct stat st;
    if (fstat(fd, &st) < 0 || !S_ISREG(st.st_mode))
      continue; /* tylko pliki zwykle */

    /* /proc/self/fd/N to dowiazanie symboliczne do otwartego pliku. */
    char link[64], path[4096];
    snprintf(link, sizeof(link), "/proc/self/fd/%d", fd);
    ssize_t n = readlink(link, path, sizeof(path) - 1);
    if (n < 0)
      continue;
    path[n] = '\0'; /* readlink NIE dopisuje '\0' */
    printf("File descriptor %d is '%s' file!\n", fd, path);

    /* Kursor jest wspoldzielony z ofiara i moze nie byc na poczatku. */
    lseek(fd, 0, SEEK_SET);
    char buf[4096];
    while ((n = read(fd, buf, sizeof(buf))) > 0)
      write(STDOUT_FILENO, buf, n);
  }
  closedir(dir);
  return 0;
}
