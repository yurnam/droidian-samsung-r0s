/* LD_PRELOAD shim for vndservicemanager on S22 Halium (selinux=0):
 * strip FLAT_BINDER_FLAG_TXN_SECURITY_CTX from BINDER_SET_CONTEXT_MGR_EXT, because the
 * kernel then fails every transaction with BR_FAILED_REPLY/-EOPNOTSUPP (security_secid_to_secctx). */
#include <stdarg.h>
extern int *__errno(void);
struct fbo { unsigned int hdr; unsigned int flags; unsigned long binder; unsigned long cookie; };
#define BINDER_SET_CONTEXT_MGR_EXT 0x4018620dUL
#define FLAG_TXN_SECURITY_CTX 0x1000
static long sys_ioctl(long fd, long req, long arg) {
  register long x0 __asm__("x0") = fd; register long x1 __asm__("x1") = req;
  register long x2 __asm__("x2") = arg; register long x8 __asm__("x8") = 29;
  __asm__ volatile("svc #0" : "+r"(x0) : "r"(x1), "r"(x2), "r"(x8) : "memory");
  return x0;
}
int ioctl(int fd, int req, ...) {
  va_list ap; va_start(ap, req); void *arg = va_arg(ap, void *); va_end(ap);
  if ((unsigned int)req == (unsigned int)BINDER_SET_CONTEXT_MGR_EXT && arg)
    ((struct fbo *)arg)->flags &= ~FLAG_TXN_SECURITY_CTX;
  long r = sys_ioctl(fd, (long)(unsigned int)req, (long)arg);
  if (r < 0 && r > -4096) { *__errno() = (int)-r; return -1; }
  return (int)r;
}
