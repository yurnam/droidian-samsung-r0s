# GPU (Samsung Xclipse 920)

Default and reliable mode: **software rendering**, Phosh/phoc with
`WLR_BACKENDS=drm,libinput` and `WLR_RENDERER=pixman` on the exynos-drm device.

## Hardware accelerated path (experimental)

The accelerated path uses wlroots' `hwcomposer` backend with Samsung's
HWC (`android.hardware.graphics.composer@2.4`) and ANGLE/Vulkan
(`vulkan.samsung.so`). Two problems had to be fixed:

1. **libhybris linker**: libhybris' bionic linker (`q.so`) crashes on
   `dlopen(NULL)`: `find_library()` sets the result to NULL and then calls
   `increment_ref_count()` on it. `libGLESv2_samsung.so` calls `dlopen(NULL)`,
   so every EGL user crashed. A patched copy of `q.so`, used only through
   `HYBRIS_LINKER_DIR=/usr/local/lib/s22-gpu/linker`, replaces that call with a
   NOP (`scripts/patch-libhybris-linker.sh`).
2. **Library search path**: there is no `/linkerconfig` on the host, so
   `vulkan.samsung.so` is not found. `HYBRIS_LD_LIBRARY_PATH` adds
   `/vendor/lib64/hw` and `/vendor/lib64/egl`.
3. **vndservicemanager / vendor services**: Samsung's HWC service registers via
   the vendor service manager. With SELinux disabled, Samsung's
   `vndservicemanager` fails transactions (see [vndservicemanager.md](vndservicemanager.md)).
   If `addService` fails, `libExynosHWCService.so` keeps a dangling pointer and
   crashes.
4. **bionic `environ`**: libhybris does not initialise bionic's `environ`.
   Samsung's `vulkan.samsung.so` walks `environ` directly and segfaults.
   `helpers/hybris-environ/s22-hybris-environ.c` is an `LD_PRELOAD` shim that only
   acts in `phoc` and points bionic's `environ` at a private copy of the glibc
   environment. Set `S22_ENVIRON_SHIM_DISABLE=1` to disable it,
   `S22_ENVIRON_SHIM_DEBUG=1` for debug output.

## Renderer selection and fallback

`s22-gpu-select.service` is pulled in by the Phosh drop-in
`phosh.service.d/20-wlroots-hwc-env.conf` before every Phosh start.
`s22-gpu-select.sh` writes `/run/s22-gpu/phosh.env` from
`/var/lib/s22-efs/gpu/phosh-gpu.env` (hwcomposer) or `phosh-pixman.env`
(software rendering). Software rendering is chosen if
`/etc/s22-gpu/force-pixman` exists, the composer is not running after 40 s, or
phoc failed twice in a row (`failcount`, reset by `s22-gpu-ok.sh` when phoc
stays alive). In pixman mode the composer is stopped because it holds the DRM
master. A phoc that hangs without exiting is not detected; use `force-pixman`
in that case.

With the GPU path, phoc reported
`GL renderer: ANGLE (Samsung Xclipse 920) on Vulkan 1.3.231`. GTK apps still
draw with cairo (`GDK_GL=disable`).

Files: `overlay/etc/systemd/system/s22-gpu-select.service`,
`overlay/usr/local/lib/s22-gpu/`, `overlay/etc/systemd/system/phosh.service.d/`,
`overlay/var/lib/s22-efs/gpu/`,
`overlay/usr/lib/droid-vendor-overlay/etc/init/android.hardware.graphics.composer@2.4-service.rc`.

## Status

The accelerated path starts, but is not yet stable: the UI froze during tests
and Firefox crashed when opening YouTube. Software rendering remains the
recommended mode.
