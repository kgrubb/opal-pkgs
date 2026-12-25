from opal_pkgs.pack import FAILED, ROOT, elf, pack, tree

LATEST = (
    "https://busybox.net/downloads/",
    "busybox-(\\d+\\.\\d+\\.\\d+)\\.tar\\.bz2",
    ".sig",
)

# GL's busybox.list minus the links its Alternatives own (and timeout, which coreutils-timeout owns).
LINKS = {
    "bin": "ash cat chgrp chmod chown cp date dd df dmesg echo egrep false fgrep fsync grep gunzip gzip ln lock login ls mkdir mknod mktemp mount mv netmsg netstat nice passwd pidof ping ping6 pwd rm rmdir sed sh sleep sync tar touch traceroute traceroute6 true umount uname usleep vi zcat",
    "sbin": "devmem halt hwclock ifconfig mkswap pivot_root poweroff reboot route start-stop-daemon switch_root sysctl udhcpc",
    "usr/bin": "[ [[ awk basename bunzip2 bzcat clear cmp crontab cut dirname du env expr find head hexdump id killall less logger md5sum mkfifo nc nslookup printf readlink reset seq sha256sum sort strings tail tee test time tr uniq wc which xargs yes",
    "usr/sbin": "arping brctl chpasswd chroot crond",
}
UP = {
    "bin": "busybox",
    "sbin": "../bin/busybox",
    "usr/bin": "../../bin/busybox",
    "usr/sbin": "../../bin/busybox",
}
ALTERNATIVES = "flock free ip kill pgrep ps top uptime"
WHERE = {
    "flock": "usr/bin",
    "free": "usr/bin",
    "ip": "sbin",
    "kill": "bin",
    "pgrep": "usr/bin",
    "ps": "bin",
    "top": "usr/bin",
    "uptime": "usr/bin",
}


def pack_pkg():
    if "busybox" not in FAILED:
        built = tree("busybox")
        have = {
            p.rsplit("/", 1)[1] for p in (built / "busybox.links").read_text().split()
        }
        want = {n for names in LINKS.values() for n in names.split()} | set(
            ALTERNATIVES.split()
        )
        if want - have:
            raise SystemExit(
                f"busybox: applets missing from the build: {sorted(want - have)}"
            )
        alts = ", ".join(
            f"100:/{WHERE[n]}/{n}:/bin/busybox" for n in ALTERNATIVES.split()
        )
        pack(
            "busybox",
            "busybox",
            "mips_siflower",
            f"""
    Depends: libc
    Alternatives: {alts}
    License: GPL-2.0
    Section: base
    Essential: yes
    Description: The Swiss Army Knife of embedded Linux
    """,
            [
                ("bin/busybox", elf(built / "busybox"), 0o755),
                (
                    "etc/init.d/cron",
                    (ROOT / "pkg" / "busybox" / "files" / "cron").read_bytes(),
                    0o755,
                ),
                *[
                    (f"{d}/{n}", UP[d])
                    for d, names in LINKS.items()
                    for n in names.split()
                ],
            ],
        )
