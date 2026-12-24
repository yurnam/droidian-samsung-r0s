# Kernel

Source: <https://github.com/yurnam/android-kernel-sm901b>, branch
[`halium-13`](https://github.com/yurnam/android-kernel-sm901b/tree/halium-13).

`halium-13` is based on the Samsung SM-S901B source import (`main`) and adds:

| Commit | Change |
|---|---|
| sched/ems: bound cpu cgroup index to CGROUP_COUNT | systemd creates more cpu cgroups than Android; avoids out-of-bounds access in EMS |
| sched/ems: freqboost: bound destination boost group index | same cause, per-cpu out-of-bounds write in freqboost |
| usb: gadget: configfs: avoid stale android_device in android_setup | panic after the initramfs debug gadget was torn down and the rootfs created a new gadget |
| bluetooth: do not BUG_ON when proto create returns no socket | kernel BUG when a Bluetooth socket was opened |
| arm64: configs: add Halium 13 / Droidian config fragments for r0s | `arch/arm64/configs/droidian/` |

## Command line

* boot.img: `console=tty0 enforcing=0 androidboot.selinux=permissive`
* vendor_boot: `androidboot.selinux=permissive bootconfig loop.max_part=7`

## Optional: CFI permissive

For experimenting with out-of-tree modules, a kernel with
`CONFIG_CFI_PERMISSIVE=y` was built. It also needs a small `kernel/cfi.c` patch
that re-exports `__cfi_slowpath` and `__ubsan_handle_cfi_check_fail_abort` with
the same prototypes/CRCs, otherwise all existing modules fail to load. This
kernel was **not** part of the tested setup and is not included in `halium-13`.
