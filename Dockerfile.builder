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

WORKDIR /work
