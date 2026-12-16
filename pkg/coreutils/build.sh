# Only timeout ships: GL installs coreutils-timeout and nothing else from coreutils.
# musl 1.1.20 has a 32-bit time_t, hence --disable-year2038.
unpack coreutils
cd "$WORK/coreutils-$(ver coreutils)"
if [ ! -x src/timeout ]; then
  kinc="-idirafter ${ZIG%/*}/lib/libc/include/any-linux-any -idirafter ${ZIG%/*}/lib/libc/include/mips-linux-any"
  ./configure --host=mipsel-linux-musl CC=$CC CFLAGS="-Os $kinc" --disable-nls \
    --without-selinux --disable-acl --disable-xattr --disable-libcap \
    --without-openssl --without-gmp --disable-year2038
  # gnulib generates lib/*.h during `all`, so a bare src/timeout target fails.
  make -j"$JOBS"
fi
