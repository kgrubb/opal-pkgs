from pathlib import Path

from opal_pkgs.pack import FAILED, load_exports, load_names, pack, so, tree

LATEST = (
    "https://github.com/libusb/libusb/releases/latest",
    r"libusb-(\d+\.\d+\.\d+)\.tar\.bz2",
    ".asc",
)

ABI = Path(__file__).resolve().parent / "abi"
ROUTER = Path(__file__).resolve().parents[1] / "zlib" / "abi"


def pack_pkg():
    if "libusb" in FAILED:
        return
    data = so(
        tree("libusb") / "libusb-1.0.so.0",
        "libusb-1.0.so.0",
        {"libc.so", "libgcc_s.so.1"},
        [],
        # The libusb_* API from the router's 1.0.22.
        load_exports(ABI / "libusb-1.0.exports"),
        undef_allow=load_names(ROUTER / "libc.exports")
        | load_names(ROUTER / "libgcc_s.exports"),
    )
    pack(
        "libusb-1.0",
        "libusb",
        "mips_siflower",
        """
    Depends: libc
    License: LGPL-2.1-or-later
    Section: libs
    Description: Library for USB device access
    """,
        [
            ("usr/lib/libusb-1.0.so.0", data, 0o644),
            ("usr/lib/libusb-1.0.so", "libusb-1.0.so.0"),
        ],
    )
