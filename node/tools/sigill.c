// LD_PRELOAD helper: on SIGILL, print the faulting address and the instruction bytes there.
#define _GNU_SOURCE
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <ucontext.h>
static void h(int sig, siginfo_t *si, void *uc_) {
  ucontext_t *uc = (ucontext_t *)uc_;
  unsigned char *pc = (unsigned char *)si->si_addr;
  char buf[256];
  unsigned long vtype = 0, vl = 0;
  int n = snprintf(buf, sizeof buf, "SIGILL pc=%p code=%d bytes=%02x %02x %02x %02x  prev=%02x %02x %02x %02x %02x %02x %02x %02x\n",
                   (void *)pc, si->si_code, pc[0], pc[1], pc[2], pc[3], pc[-8], pc[-7], pc[-6], pc[-5], pc[-4], pc[-3], pc[-2], pc[-1]);
  write(2, buf, n);
  FILE *f = fopen("/tmp/sigill.bin", "wb");
  if (f) { fwrite(pc - 32, 1, 48, f); fclose(f); }
  (void)uc; (void)vtype; (void)vl;
  _exit(132);
}
__attribute__((constructor)) static void init(void) {
  struct sigaction sa; memset(&sa, 0, sizeof sa);
  sa.sa_sigaction = h; sa.sa_flags = SA_SIGINFO;
  sigaction(SIGILL, &sa, 0);
}
