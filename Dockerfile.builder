FROM debian:testing

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    live-build \
    debootstrap \
    debian-archive-keyring \
    curl \
    gnupg \
    ca-certificates \
    xorriso \
    squashfs-tools \
    dosfstools \
    mtools \
    cpio \
    isolinux \
    syslinux-common \
    grub-pc-bin \
    grub-efi-amd64-bin \
    grub-common \
    shim-signed \
    zstd \
    xz-utils \
    python3 \
    dpkg-dev \
    && rm -rf /var/lib/apt/lists/*

# Divert /usr/bin/mksquashfs so live-build always applies 1 MiB blocks + x86 BCJ filter
# (even when invoked by full path or with a sanitized PATH), keeping SquashFS well under 4 GiB.
RUN dpkg-divert --local --rename --add /usr/bin/mksquashfs && \
    cat <<'EOF' > /usr/bin/mksquashfs && chmod 0755 /usr/bin/mksquashfs
#!/bin/sh
has_xz=0
for a in "$@"; do
    if [ "$a" = "xz" ]; then
        has_xz=1
        break
    fi
done
if [ "$has_xz" -eq 1 ]; then
    echo "I: [On Your Own] mksquashfs wrapper applying: -b 1M -Xbcj x86 -Xdict-size 100%" >&2
    # Rebuild argv without any pre-existing -b <size>, -Xbcj <filter>, or -Xdict-size <size>
    tmp_args="$(mktemp)"
    skip_next=0
    for a in "$@"; do
        if [ "$skip_next" -eq 1 ]; then
            skip_next=0
            continue
        fi
        case "$a" in
            -b|-Xbcj|-Xdict-size)
                skip_next=1
                continue
                ;;
        esac
        printf '%s\0' "$a" >> "$tmp_args"
    done
    exec python3 - "$tmp_args" <<'PYEOF'
import os, sys
path = sys.argv[1]
with open(path, "rb") as f:
    args = [x.decode("utf-8", "surrogateescape") for x in f.read().split(b"\0") if x]
os.unlink(path)
args.extend(["-b", "1M", "-Xbcj", "x86", "-Xdict-size", "100%"])
os.execv("/usr/bin/mksquashfs.distrib", ["/usr/bin/mksquashfs.distrib"] + args)
PYEOF
fi
exec /usr/bin/mksquashfs.distrib "$@"
EOF

WORKDIR /work
