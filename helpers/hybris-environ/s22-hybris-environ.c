#define _GNU_SOURCE
/* s22-hybris-environ: libhybris does not initialise bionic's environ; Samsung's
   vulkan.samsung.so (used by ANGLE GLES) walks environ directly and segfaults.
   LD_PRELOAD shim; acts only in processes named "phoc" (no-op elsewhere).
   Points bionic environ at a private copy of the glibc environment. */
#include <dlfcn.h>
#include <errno.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
extern char **environ;
typedef void *(*adlopen_t)(const char *, int);
typedef void *(*adlsym_t)(void *, const char *);
__attribute__((constructor)) static void s22_fix_bionic_environ(void) {
    if (getenv("S22_ENVIRON_SHIM_DISABLE")) return;
    if (strcmp(program_invocation_short_name, "phoc") != 0) return;
    void *hc = dlopen("libhybris-common.so.1", RTLD_NOW | RTLD_GLOBAL);
    if (!hc) { if (getenv("S22_ENVIRON_SHIM_DEBUG")) fprintf(stderr, "s22-shim: no hybris-common\n"); return; }
    adlopen_t adlopen = (adlopen_t)dlsym(hc, "android_dlopen");
    adlsym_t adlsym = (adlsym_t)dlsym(hc, "android_dlsym");
    if (!adlopen || !adlsym) return;
    void *h = adlopen("libc.so", RTLD_NOW);
    if (!h) return;
    char ***benv = (char ***)adlsym(h, "environ");
    if (getenv("S22_ENVIRON_SHIM_DEBUG")) { fprintf(stderr, "s22-shim: h=%p benv=%p val=%p\n", h, (void*)benv, benv ? (void*)*benv : NULL); }
    if (!benv || *benv) return;
    size_t n = 0; while (environ && environ[n]) n++;
    char **copy = calloc(n + 1, sizeof(char *));
    if (!copy) return;
    for (size_t i = 0; i < n; i++) copy[i] = strdup(environ[i]);
    *benv = copy;
}
