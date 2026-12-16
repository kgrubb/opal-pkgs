# Drop-in for GL's busybox 1.29.3: OpenWrt's 1.38.0 patches and default config, built static.
unpack busybox
cfg=$(src busybox-config)
cd "$WORK/busybox-$(ver busybox)"
if [ ! -x busybox ]; then
  if [ ! -f .opal-patched ]; then
    # A release that already has a backport skips it. One that conflicts fails the build.
    for p in "$ROOT"/pkg/busybox/patches/*.patch; do
      patch -R -p1 -s -f --dry-run < "$p" >/dev/null 2>&1 && continue
      patch -p1 < "$p" || exit 1
    done
    : >.opal-patched
  fi
  # OpenWrt's Config-defaults.in as a .config: the first default whose condition holds.
  # IPV6 is the only condition true on the Opal.
  awk '
    /^config BUSYBOX_DEFAULT_/ { sym = substr($2, 17); done = 0; next }
    /^\tdefault / && sym != "" && !done {
      v = $0; sub(/^\tdefault /, "", v)
      if (v ~ / if /) { if (v !~ / if IPV6$/) next; sub(/ if IPV6$/, "", v) }
      if (v == "y") print "CONFIG_" sym "=y"
      else if (v == "n") print "# CONFIG_" sym " is not set"
      else print "CONFIG_" sym "=" v
      done = 1
    }' "$cfg" | grep -vE '^(# )?CONFIG_(STATIC|CROSS_COMPILER_PREFIX|EXTRA_CFLAGS|ARPING|BUNZIP2|BZCAT|CHPASSWD|DEVMEM|USLEEP)[ =]' >.config
  # Applets GL enables on top of OpenWrt's defaults.
  printf 'CONFIG_%s=y\n' ARPING BUNZIP2 BZCAT CHPASSWD DEVMEM USLEEP >>.config
  kinc="-idirafter ${ZIG%/*}/lib/libc/include/any-linux-any -idirafter ${ZIG%/*}/lib/libc/include/mips-linux-any"
  printf 'CONFIG_STATIC=y\nCONFIG_CROSS_COMPILER_PREFIX=""\nCONFIG_EXTRA_CFLAGS="%s"\n' "$kinc" >>.config
  # kbuild partial-links each dir with $(LD) -r. zig cc makes that a full link, so use lld itself.
  # Host ar (BSD on macOS) refuses the empty built-in.o archives.
  # musl's libc.a has crypt, m and rt, and the static wrapper only filters -lm and -lrt.
  # The wrapper links with -s already, and host strip cannot read MIPS ELF.
  set -- CC="$CC" LD="$ZIG ld.lld -m elf32ltsmip" AR=mipsel-linux-musl-ar HOSTCC=cc LDLIBS= SKIP_STRIP=y
  yes n | make "$@" oldconfig >/dev/null
  make -j"$JOBS" "$@" busybox busybox.links || exit 1
fi
