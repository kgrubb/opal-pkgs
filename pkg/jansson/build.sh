# Drop-in libjansson.so.4 (stock is 2.13.1). GL's consumers import only the public json_* API.
# configure only generates the headers. libtool can't link a cross shared library here.
unpack jansson
cd "$WORK/jansson-$(ver jansson)"
if [ ! -f libjansson.so.4 ]; then
  ./configure --host=mipsel-linux-musl CC=mipsel-musl-so-cc CFLAGS="-Os" >/dev/null || exit 1
  printf '{ global: json_*; jansson_*; local: *; };\n' >exports.map
  mipsel-musl-so-cc -shared -fPIC -Os -DHAVE_CONFIG_H -I. -Isrc -o libjansson.so.4 src/*.c \
    -Wl,-soname,libjansson.so.4,--version-script,exports.map \
    -Wl,--no-as-needed "$SYSROOT_SO/lib/libgcc_s.so.1" || exit 1
fi
