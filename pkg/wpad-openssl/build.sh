# Drop-in for GL's wpad-openssl 2019-08-08-ca8c2bd2-4: Siflower's SDK patch set (siflower/)
# plus the OpenWrt 19.07 security backports it lacks (patches/).
# Links the router's own libubox, libubus, libuci, libnl-tiny and the feed's libopenssl.
unpack libubox
unpack ubus
unpack uci
unpack libnl-tiny
unpack libopenssl
unpack wpad-openssl
ubox=$WORK/libubox-$(ver libubox)
ubus=$WORK/ubus-$(ver ubus)
uci=$WORK/uci-$(ver uci)
nl=$WORK/libnl-tiny-$(ver libnl-tiny)
ssl=$WORK/libopenssl-$(ver libopenssl)
src=$WORK/wpad-openssl-$(ver wpad-openssl)
me=$ROOT/pkg/wpad-openssl
cc=mipsel-musl-so-cc
if [ ! -x "$src/wpad" ]; then
  # Link-time copies of the router's libraries, from the same commits GL ships. Not packed.
  libs=$src/opal-libs
  mkdir -p "$libs/include/libubox"
  cp "$ubox"/*.h "$libs/include/libubox/"
  cp "$ubus"/*.h "$uci"/uci.h "$uci"/uci_blob.h "$libs/include/"
  : >"$libs/include/uci_config.h"
  # libubox's list.h would shadow hostapd's, so only the library builds see its directory.
  inc="-I$libs/include -I$nl/include"
  shlib() {
    name=$1
    shift
    $cc -shared -Os -fPIC -D_GNU_SOURCE $inc -I"$libs/include/libubox" -o "$libs/$name" "$@" -L"$libs" \
      -Wl,-soname,"$name" || exit 1
  }
  (cd "$ubox" && shlib libubox.so avl.c avl-cmp.c blob.c blobmsg.c uloop.c usock.c \
    ustream.c ustream-fd.c vlist.c utils.c safe_list.c runqueue.c md5.c kvlist.c ulog.c base64.c)
  (cd "$ubus" && shlib libubus.so -DUBUS_UNIX_SOCKET='"/var/run/ubus.sock"' -DUBUS_MAX_MSGLEN=1048576 libubus.c libubus-io.c libubus-obj.c libubus-sub.c \
    libubus-req.c libubus-acl.c -lubox)
  (cd "$uci" && shlib libuci.so -DUCI_PREFIX='"/usr"' libuci.c file.c util.c delta.c parse.c blob.c -lubox)
  (cd "$nl" && shlib libnl-tiny.so attr.c cache.c cache_mngt.c error.c genl.c genl_ctrl.c \
    genl_family.c genl_mngt.c handlers.c msg.c nl.c object.c socket.c unl.c)

  # OpenWrt's Build/Prepare: copy src/ over the tree, then apply patches in name order.
  if [ ! -f "$src/.opal-patched" ]; then
    cp -R "$me/siflower/src/." "$src/"
    for p in $( (ls "$me"/siflower/patches/*.patch "$me"/patches/*.patch) | awk -F/ '{print $NF "\t" $0}' | LC_ALL=C sort | cut -f2); do
      patch -d "$src" -p1 -s -N < "$p" || exit 1
    done
    : >"$src/.opal-patched"
  fi
  cp "$me/siflower/files/hostapd-full.config" "$src/hostapd/.config"
  cp "$me/siflower/files/wpa_supplicant-full.config" "$src/wpa_supplicant/.config"

  # OpenWrt's wpad-openssl variant: full config, OpenSSL, nl80211 with 11n/11ac/11w.
  opts="CONFIG_ACS=y CONFIG_DRIVER_NL80211=y CONFIG_IEEE80211N=y CONFIG_IEEE80211AC=y
    CONFIG_IEEE80211W=y CONFIG_DRIVER_WEXT= CONFIG_TLS=openssl CONFIG_SAE=y CONFIG_OWE=y
    CONFIG_SUITEB192=y CONFIG_AP=y CONFIG_MESH=y NEED_RFKILL=y"
  # GCC 7 only warned on these. hostapd.c calls rsn_preauth_iface_deinit() without its header,
  # and Siflower's patches use implicit int and bare returns.
  old="-Wno-error=implicit-function-declaration -Wno-error=implicit-int -Wno-error=return-mismatch"
  old="$old -Wno-error=int-conversion -Wno-error=incompatible-pointer-types"
  cflags="-Os $old $inc -I$ssl/include -I$src/src/crypto -DCONFIG_LIBNL20 -D_GNU_SOURCE"
  ldlibs="-L$libs -L$ssl -lubox -lubus -luci -lnl-tiny -lcrypto -lssl"
  # CFLAGS goes in the environment so each Makefile can append its own -I paths.
  run() {
    dir=$1
    shift
    # shellcheck disable=SC2086
    CFLAGS="$cflags" make -C "$src/$dir" -j"$JOBS" CC=$cc AR=mipsel-linux-musl-ar $opts LIBS="$ldlibs" LIBS_c="" BCHECK= "$@"
  }
  # One CFLAGS set for both halves, so the shared objects in the multicall binary agree.
  all="$(run hostapd -s MULTICALL=1 dump_cflags) $(run wpa_supplicant -s MULTICALL=1 dump_cflags)"
  # The recipe shell strips one level of quotes, so escape them like OpenWrt's .cflags step.
  multi=$(printf '%s' "$all" | sed -e 's,-n ,,g' -e 's/"/\\"/g')
  run hostapd MULTICALL=1 CFLAGS="$multi" hostapd_cli hostapd_multi.a || exit 1
  run wpa_supplicant MULTICALL=1 CFLAGS="$multi" wpa_cli wpa_supplicant_multi.a || exit 1
  # The wrapper treats a .c on the link line as a configure probe, so compile it first.
  $cc -Os -c -o "$src/multicall.o" "$me/siflower/files/multicall.c" || exit 1
  # shellcheck disable=SC2086
  $cc -o "$src/wpad" "$src/multicall.o" \
    "$src/hostapd/hostapd_multi.a" "$src/wpa_supplicant/wpa_supplicant_multi.a" $ldlibs || exit 1
fi
