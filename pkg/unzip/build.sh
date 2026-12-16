# unzip 6.0 is the last Info-ZIP release. Debian's patch series carries the CVE fixes.
unpack unzip
unpack unzip-src
deb=$WORK/unzip-$(ver unzip)
cd "$WORK/unzip-src-$(ver unzip-src)"
if [ ! -x unzip ]; then
  if [ ! -f .opal-patched ]; then
    while read -r p; do
      case $p in '' | '#'*) continue ;; esac
      patch -p1 -s < "$deb/patches/$p" || exit 1
    done < "$deb/patches/series"
    : >.opal-patched
  fi
  # Debian's DEFINES minus USE_BZIP2: the router has no libbz2, and stock unzip links none.
  make -f unix/Makefile CC="$CC" LF2="" \
    CF="-Os -I. -DACORN_FTYPE_NFS -DWILD_STOP_AT_DIR -DLARGE_FILE_SUPPORT -DUNICODE_SUPPORT \
-DUNICODE_WCHAR -DUTF8_MAYBE_NATIVE -DNO_LCHMOD -DDATE_FORMAT=DF_YMD -DIZ_HAVE_UXUIDGID \
-DNOMEMCPY -DNO_WORKING_ISPRINT" unzips || exit 1
fi
