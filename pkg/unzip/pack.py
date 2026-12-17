from opal_pkgs.pack import FAILED, elf, pack, tree

# Follows Debian's patch revisions. Debian signs the .dsc, not the tarball.
LATEST = (
    "https://deb.debian.org/debian/pool/main/u/unzip/",
    r"unzip_(6\.0-\d+)\.debian\.tar\.xz",
    None,
)


def pack_pkg():
    if "unzip" not in FAILED:
        src = tree("unzip-src")
        pack(
            "unzip",
            "unzip",
            "mips_siflower",
            """
    Depends: libc
    License: BSD-4-Clause
    Section: utils
    Description: De-archiver for .zip files, with Debian's security patches
    """,
            [
                ("usr/bin/unzip", elf(src / "unzip"), 0o755),
                ("usr/bin/funzip", elf(src / "funzip"), 0o755),
                ("usr/bin/unzipsfx", elf(src / "unzipsfx"), 0o755),
                ("usr/bin/zipgrep", (src / "unix" / "zipgrep").read_bytes(), 0o755),
                ("usr/bin/zipinfo", "unzip"),
            ],
        )
