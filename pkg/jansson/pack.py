from pathlib import Path

from opal_pkgs.pack import FAILED, load_exports, load_names, pack, so, tree

LATEST = (
    "https://github.com/akheron/jansson/releases/latest",
    r"jansson-(\d+\.\d+(?:\.\d+)?)\.tar\.gz",
    ".asc",
)

ABI = Path(__file__).resolve().parent / "abi"
ROUTER = Path(__file__).resolve().parents[1] / "zlib" / "abi"


def pack_pkg():
    if "jansson" in FAILED:
        return
    data = so(
        tree("jansson") / "libjansson.so.4",
        "libjansson.so.4",
        {"libc.so", "libgcc_s.so.1"},
        [],
        # The json_* API from the router's 2.13.1, the only symbols its 15 consumers import.
        load_exports(ABI / "libjansson.exports"),
        undef_allow=load_names(ROUTER / "libc.exports")
        | load_names(ROUTER / "libgcc_s.exports"),
    )
    pack(
        "jansson",
        "jansson",
        "mips_siflower",
        """
    Depends: libc
    License: MIT
    Section: libs
    Description: C library for working with JSON data
    """,
        [
            ("usr/lib/libjansson.so.4", data, 0o644),
            ("usr/lib/libjansson.so", "libjansson.so.4"),
        ],
    )
