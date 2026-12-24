# GPU (Samsung Xclipse 920)

Default and reliable mode: **software rendering**, Phosh/phoc with
`WLR_BACKENDS=drm,libinput` and `WLR_RENDERER=pixman` on the exynos-drm device.

## Hardware accelerated path (experimental)

The accelerated path uses wlroots' `hwcomposer` backend with Samsung's
HWC (`android.hardware.graphics.composer@2.4`) and ANGLE/Vulkan
(`vulkan.samsung.so`). Two problems had to be fixed:

1. **vndservicemanager / vendor services**: Samsung's HWC service registers via
   the vendor service manager. With SELinux disabled, Samsung's
   `vndservicemanager` fails transactions (see [vndservicemanager.md](vndservicemanager.md)).
   If `addService` fails, `libExynosHWCService.so` keeps a dangling pointer and
   crashes.
2. **bionic `environ`**: libhybris does not initialise bionic's `environ`.
   Samsung's `vulkan.samsung.so` walks `environ` directly and segfaults.
   `helpers/hybris-environ/s22-hybris-environ.c` is an `LD_PRELOAD` shim that only
   acts in `phoc` and points bionic's `environ` at a private copy of the glibc
   environment. Set `S22_ENVIRON_SHIM_DISABLE=1` to disable it,
   `S22_ENVIRON_SHIM_DEBUG=1` for debug output.

In addition, a patched copy of libhybris' bionic linker
(`/usr/lib/aarch64-linux-gnu/libhybris/linker/q.so`) is used for this path, in
which one call to `soinfo::increment_ref_count()` in `do_dlopen()` is replaced
by a NOP (`scripts/patch-libhybris-linker.sh`).

On the device the GPU/software selection is handled by
`s22-gpu-select` (`/usr/local/lib/s22-gpu/s22-gpu-select.sh`,
`s22-gpu-ok.sh`, drop-ins under `/etc/systemd/system/phosh.service.d/`), with a
fallback to software rendering.

## Status

The accelerated path starts, but is not yet stable: the UI froze during tests
and Firefox crashed when opening YouTube. Software rendering remains the
recommended mode.
