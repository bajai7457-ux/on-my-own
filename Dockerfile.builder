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
    && rm -rf /var/lib/apt/lists/*

# Compress xz SquashFS with 1 MiB blocks + x86 BCJ filter to keep live SquashFS comfortably under 4 GiB
RUN cat <<'EOF' > /usr/local/bin/mksquashfs && chmod 0755 /usr/local/bin/mksquashfs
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
    set -- "$@" --__OYO_END__
    while [ "$1" != "--__OYO_END__" ]; do
        cur="$1"; shift
        if [ "$cur" = "-b" ]; then
            [ "$1" != "--__OYO_END__" ] && shift
            continue
        fi
        set -- "$@" "$cur"
    done
    shift
    exec /usr/bin/mksquashfs "$@" -b 1M -Xbcj x86 -Xdict-size 100%
fi
exec /usr/bin/mksquashfs "$@"
EOF

WORKDIR /work
