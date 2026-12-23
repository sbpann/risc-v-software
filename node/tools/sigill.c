// LD_PRELOAD helper: on SIGILL, print the faulting address, the instruction bytes there, and
// which mapped file (if any) the address belongs to.
#define _GNU_SOURCE
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
static void h(int sig, siginfo_t *si, void *uc) {
  unsigned char *pc = (unsigned char *)si->si_addr;
  char buf[512];
  int n = snprintf(buf, sizeof buf, "SIGILL pid=%d pc=%p code=%d bytes=%02x %02x %02x %02x\n",
                   getpid(), (void *)pc, si->si_code, pc[0], pc[1], pc[2], pc[3]);
  if (write(2, buf, n)) {}
  FILE *m = fopen("/proc/self/maps", "r");
  if (m) {
    char line[512];
    while (fgets(line, sizeof line, m)) {
      unsigned long a, b;
      if (sscanf(line, "%lx-%lx", &a, &b) == 2 && (unsigned long)pc >= a && (unsigned long)pc < b) {
        n = snprintf(buf, sizeof buf, "  in mapping: %s  offset in mapping: 0x%lx\n", line, (unsigned long)pc - a);
        if (write(2, buf, n)) {}
      }
    }
    fclose(m);
  }
  FILE *f = fopen("/tmp/sigill.bin", "wb");
  if (f) { fwrite(pc - 32, 1, 48, f); fclose(f); }
  (void)sig; (void)uc;
  _exit(132);
}
__attribute__((constructor)) static void init(void) {
  struct sigaction sa; memset(&sa, 0, sizeof sa);
  sa.sa_sigaction = h; sa.sa_flags = SA_SIGINFO;
  sigaction(SIGILL, &sa, 0);
}
