from opal_pkgs.pack import FAILED, exe, pack, tree

# Follows Siflower's SDK, which GL's build comes from. No signature, like ustream-ssl.
LATEST = (
    "https://raw.githubusercontent.com/Siflower/1806_SDK/release2.0.0/openwrt-18.06/package/network/services/hostapd/Makefile",
    r"PKG_SOURCE_DATE:=(\d{4}-\d{2}-\d{2})",
    None,
)

# GL's wpad links the same set, plus libgcc_s.so.1 which the link wrapper always adds.
NEEDED = [
    "libc.so",
    "libubox.so",
    "libubus.so",
    "libuci.so",
    "libnl-tiny.so",
    "libssl.so.1.1",
    "libcrypto.so.1.1",
]


def pack_pkg():
    if "wpad-openssl" not in FAILED:
        wpad = exe(tree("wpad-openssl") / "wpad", [*NEEDED, "libgcc_s.so.1"], NEEDED)
        pack(
            "wpad-openssl",
            "wpad-openssl",
            "mips_siflower",
            """
    Depends: libc, libnl-tiny, hostapd-common, libubus, libuci, libopenssl
    Conflicts: hostapd, hostapd-basic, hostapd-mini, hostapd-openssl, hostapd-wolfssl, wpad, wpad-mesh-openssl, wpad-mesh-wolfssl, wpad-basic, wpad-basic-wolfssl, wpad-mini
    Provides: hostapd, wpa-supplicant
    License: BSD-3-Clause
    Section: net
    Description: IEEE 802.1x/WPA/EAP/RADIUS Authenticator and Supplicant (Siflower patches, 19.07 security fixes)
    """,
            [
                ("usr/sbin/wpad", wpad, 0o755),
                ("usr/sbin/hostapd", "wpad"),
                ("usr/sbin/wpa_supplicant", "wpad"),
            ],
        )
