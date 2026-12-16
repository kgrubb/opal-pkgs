from opal_pkgs.pack import FAILED, elf, pack, tree

LATEST = (
    "https://ftp.gnu.org/gnu/coreutils/",
    "coreutils-([\\d.]+)\\.tar\\.xz",
    ".sig",
)


def pack_pkg():
    if "coreutils" not in FAILED:
        # Empty like stock: coreutils-timeout depends on it.
        pack(
            "coreutils",
            "coreutils",
            "mips_siflower",
            """
    Depends: libc
    License: GPL-3.0-or-later
    Section: utils
    Description: Full versions of standard GNU utilities
    """,
            [],
        )
        pack(
            "coreutils-timeout",
            "coreutils",
            "mips_siflower",
            """
    Depends: libc, coreutils
    Alternatives: 300:/usr/bin/timeout:/usr/bin/gnu-timeout
    License: GPL-3.0-or-later
    Section: utils
    Description: Full version of standard GNU timeout utility
    """,
            [
                (
                    "usr/bin/gnu-timeout",
                    elf(tree("coreutils") / "src" / "timeout"),
                    0o755,
                )
            ],
        )
