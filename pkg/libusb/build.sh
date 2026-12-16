# Drop-in libusb-1.0.so.0 (stock is 1.0.22). usbmode and usbmuxd load it.
# configure only generates config.h. libtool can't link a cross shared library here.
unpack libusb
cd "$WORK/libusb-$(ver libusb)"
if [ ! -f libusb-1.0.so.0 ]; then
  ./configure --host=mipsel-linux-musl CC=mipsel-musl-so-cc CFLAGS="-Os" --disable-udev >/dev/null || exit 1
  printf '{ global: libusb_*; local: *; };\n' >exports.map
  mipsel-musl-so-cc -shared -fPIC -Os -DHAVE_CONFIG_H -I. -Ilibusb -Ilibusb/os -o libusb-1.0.so.0 \
    libusb/core.c libusb/descriptor.c libusb/hotplug.c libusb/io.c libusb/strerror.c libusb/sync.c \
    libusb/os/events_posix.c libusb/os/threads_posix.c libusb/os/linux_usbfs.c libusb/os/linux_netlink.c \
    -Wl,-soname,libusb-1.0.so.0,--version-script,exports.map \
    -Wl,--no-as-needed "$SYSROOT_SO/lib/libgcc_s.so.1" || exit 1
fi
