# vndservicemanager

Samsung's `vndservicemanager` registers itself as context manager of
`/dev/vndbinder` with `BINDER_SET_CONTEXT_MGR_EXT` and
`FLAT_BINDER_FLAG_TXN_SECURITY_CTX`. With SELinux disabled
(`selinux=0` / `enforcing=0`, as used by Halium), the kernel cannot create the
security context and fails every transaction with `BR_FAILED_REPLY` /
`-EOPNOTSUPP` (`security_secid_to_secctx`). As a result no vendor HAL could
register, e.g. the Samsung HWC service.

## Fix

`helpers/nosecctx/nosecctx.c` builds `libnosecctx.so`, a small `LD_PRELOAD`
library for the bionic `vndservicemanager`. It intercepts `ioctl()` and clears
`FLAT_BINDER_FLAG_TXN_SECURITY_CTX` from `BINDER_SET_CONTEXT_MGR_EXT` calls.

The library is loaded through the `vndservicemanager` init rc in the droid
vendor overlay (`overlay/usr/lib/droid-vendor-overlay/etc/init/vndservicemanager.rc`):

```
setenv LD_PRELOAD /vendor/lib64/libselinux_stubs.so:/vendor/lib64/libnosecctx.so
```

The library itself is installed as
`/usr/lib/droid-vendor-overlay/lib64/libnosecctx.so` (built by
`scripts/build-helpers.sh`).
