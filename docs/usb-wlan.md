# Optional: external USB WLAN adapters

The internal QCA6490 WLAN works in client mode. For monitor mode with injection
(e.g. for testing), external USB adapters were evaluated on this kernel:

| Adapter | Chip | Result |
|---|---|---|
| Cudy AX900 USB-C Nano (WU900C) | AICSemi AIC8800D80 | works: 2.4/5 GHz, monitor mode and injection, no CFI crash |
| RTL8188FU sticks | Realtek RTL8188FU | driver crashes the kernel in monitor mode (CFI / driver bugs); not recommended |

The AIC8800D80 driver was built from <https://github.com/shenmintao/aic8800d80>
with `CONFIG_RWNX_MON_XMIT=y`, `CONFIG_USE_FW_REQUEST=y` (the Android kernel does
not export `kernel_read`) and `CONFIG_GKI=y`, against this kernel. Out-of-tree
modules must be compatible with the kernel's CFI (`CONFIG_CFI_CLANG=y`);
modules built with a different timer callback signature caused CFI panics.

This is optional and not part of the Droidian phone functionality.
