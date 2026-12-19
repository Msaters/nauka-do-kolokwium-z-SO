/* Zadanie 3.1 -- reaper. Rozwiazanie wzorcowe. */
#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/prctl.h>
#include <sys/wait.h>
#include <unistd.h>

int main(void) {
  setvbuf(stdout, NULL, _IONBF, 0);

  /* Glowny proces przygarnia osierocone procesy potomne (zamiast init). */
  if (prctl(PR_SET_CHILD_SUBREAPER, 1) < 0) {
    perror("prctl");
    return 1;
  }

  pid_t syn = fork();
  if (syn == 0) {
    setpgid(0, 0); /* nowa grupa procesow o numerze = PID syna */
    pid_t wnuk = fork();
    if (wnuk == 0) {
      pause(); /* czeka na sygnal; SIGINT z domyslna akcja go zabije */
      _exit(0);
    }
    _exit(0); /* syn umiera -> wnuk zostaje sierota */
  }
  /* Rodzic tez ustawia grupe syna -- unikamy wyscigu (kto pierwszy, ten ustawi). */
  setpgid(syn, syn);

  int status;
  waitpid(syn, &status, 0);
  printf("glowny: syn zakonczony (exit %d)\n", WEXITSTATUS(status));

  /* Diagnostyka na stderr: kto jest rodzicem wnuka. */
  pid_t ps = fork();
  if (ps == 0) {
    dup2(STDERR_FILENO, STDOUT_FILENO);
    execlp("ps", "ps", "-o", "pid,ppid,pgrp,stat,cmd", NULL);
    _exit(127);
  }
  waitpid(ps, NULL, 0);

  /* Nie znamy PID-u wnuka, ale znamy jego grupe (= PID syna). */
  kill(-syn, SIGINT);
  printf("glowny: wyslano SIGINT do grupy %s\n", "syna");

  /* waitpid(-1) dziala tylko dla wlasnych dzieci -- wnuk jest nim po przygarnieciu. */
  pid_t pid;
  while ((pid = waitpid(-1, &status, 0)) > 0) {
    if (WIFSIGNALED(status))
      printf("glowny: pogrzebano wnuka (signal %d)\n", WTERMSIG(status));
    else
      printf("glowny: pogrzebano wnuka (exit %d)\n", WEXITSTATUS(status));
  }
  if (errno == ECHILD)
    printf("glowny: brak dalszych dzieci\n");
  return 0;
}
