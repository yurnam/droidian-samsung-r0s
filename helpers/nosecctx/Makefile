# Builds libnosecctx.so for the Android (bionic) vndservicemanager.
# Set NDK to an Android NDK root to use its clang, e.g.
#   make NDK=$HOME/Android/Sdk/ndk/25.2.9519653
OUT ?= .
API ?= 31

ifneq ($(NDK),)
  HOST_TAG := linux-x86_64
  CC := $(NDK)/toolchains/llvm/prebuilt/$(HOST_TAG)/bin/aarch64-linux-android$(API)-clang
else
  CC ?= clang
  TARGET := --target=aarch64-linux-android$(API)
endif

all: $(OUT)/libnosecctx.so

$(OUT)/libnosecctx.so: nosecctx.c
	$(CC) $(TARGET) -shared -fPIC -O2 -nostdlib -fno-stack-protector -fuse-ld=lld -Wl,-soname,libnosecctx.so -o $@ $<

clean:
	rm -f $(OUT)/libnosecctx.so
