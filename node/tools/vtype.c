// Asks the processor directly: is SEW=64 with LMUL=1/2 a supported vector configuration?
#include <stdio.h>
static unsigned long try_cfg(int which, unsigned long *vl) {
  unsigned long vtype, l;
  if (which == 0) __asm__ volatile(".option push\n.option arch,+v\nvsetivli %1,2,e64,mf2,ta,mu\ncsrr %0,vtype\n.option pop" : "=r"(vtype), "=r"(l));
  else if (which == 1) __asm__ volatile(".option push\n.option arch,+v\nvsetivli %1,2,e64,m1,ta,mu\ncsrr %0,vtype\n.option pop" : "=r"(vtype), "=r"(l));
  else __asm__ volatile(".option push\n.option arch,+v\nvsetivli %1,4,e32,mf2,ta,mu\ncsrr %0,vtype\n.option pop" : "=r"(vtype), "=r"(l));
  *vl = l; return vtype;
}
int main(void) {
  unsigned long vlenb, vl, vt;
  __asm__ volatile(".option push\n.option arch,+v\ncsrr %0,vlenb\n.option pop" : "=r"(vlenb));
  printf("VLEN = %lu bits\n", vlenb * 8);
  const char *n[] = {"e64,mf2 (what V8 sets)", "e64,m1", "e32,mf2"};
  for (int i = 0; i < 3; i++) { vt = try_cfg(i, &vl); printf("%-24s vtype=0x%016lx vill=%lu vl=%lu\n", n[i], vt, vt >> 63, vl); }
  return 0;
}
