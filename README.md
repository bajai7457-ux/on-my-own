# On Your Own Linux

A custom, beginner-friendly, all-round **Debian Testing (`forky`, amd64)** live & installable Linux distribution featuring the **COSMIC desktop environment**, built reproducibly with **`live-build`**.

> **Safety Warning:** Always test newly built `.iso` images inside **QEMU** or **VirtualBox** first. Flashing an ISO to a USB drive or running the Calamares installer on a physical disk can **permanently erase all data** on the selected drive.

---

## Key Specs

- **Base:** Debian Testing (`forky`, 64-bit `amd64`)
- **Build tool:** `live-build` (run natively on Debian or via the included `Dockerfile.builder`)
- **Desktop:** COSMIC Epoch 1.12.0 + COSMIC Greeter login screen
- **Graphics & Firmware:** Open-source Intel/AMD Mesa/Vulkan/VA-API + CPU microcode + modern Wi-Fi/GPU firmware by default; optional NVIDIA installer helper (`install-nvidia-driver`)
- **Apps:** Firefox ESR, LibreOffice, VLC, GIMP, VSCodium, Git, Python 3 (`pip` + `venv`), Steam (`steam-installer` + `i386` Mesa/Vulkan), Flatpak (+ `enable-flathub` helper), `fastfetch`, `htop`
- **Branding:** Custom "On Your Own" OS identity (preserved across `base-files` upgrades), logo, wallpaper, Plymouth boot splash, GRUB (UEFI) & ISOLINUX (BIOS) boot menus
- **Installer:** Calamares (rebranded for On Your Own, patched to keep Debian `forky` sources + `contrib non-free non-free-firmware`)

---

## COSMIC Source & Risks

As of December 2026, Debian's official [COSMIC Team](https://wiki.debian.org/Teams/CosmicTeam) is still packaging COSMIC and its Rust dependencies for `forky`, so the full desktop is **not yet available from official Debian APT repositories**.

This build uses the unofficial, community-maintained signed APT repository:
- **Repo:** [`lcheylus/cosmic-debian`](https://github.com/lcheylus/cosmic-debian) (`forky main`, `amd64`)
- **Key fingerprint:** `3D82C9D6E031C515DE419728633BAEF91160FC31`

VSCodium is pulled from its official maintainer's Debian repository:
- **Repo:** `https://download.vscodium.com/debs` (`vscodium main`, `amd64`)
- **Key fingerprint:** `1302DE60231889FE1EBACADC54678CF75A278D9C`

**Risks of unofficial repositories:**
1. **Trust / supply-chain risk:** Packages run as root and are built outside Debian's official build infrastructure and security team.
2. **Breakage on Testing updates:** `forky` updates shared libraries frequently; third-party rebuilds can briefly lag behind.
3. **Delayed security fixes:** COSMIC and VSCodium security updates depend on their respective maintainers.
4. **Future migration:** When Debian finishes packaging official COSMIC into `forky`, plan to remove the third-party repo and transition to official Debian packages.

---

## Repository Layout (By Stage)

```text
Dockerfile.builder                                 # Debian Testing container with live-build 1:20250814+
iso-builder/
├── auto/config                                    # Stage 1: Core live-build settings (forky, amd64, hybrid ISO)
├── keys/                                          # Verified APT signing keys for COSMIC & VSCodium
├── branding-assets/                               # Source artwork (logo, wallpaper, boot splashes)
└── config/
    ├── archives/                                  # Stages 2 & 4: Build-time APT repos & keys
    ├── package-lists/
    │   ├── base.list.chroot                       # Stage 1: live-boot, live-config, NetworkManager, sudo
    │   ├── cosmic.list.chroot                     # Stage 2: COSMIC DE, Greeter, PipeWire, Bluetooth, fonts
    │   ├── drivers.list.chroot                    # Stage 3: Intel/AMD Mesa, Vulkan, firmware, microcode
    │   ├── apps.list.chroot                       # Stage 4: Firefox ESR, LibreOffice, VLC, GIMP, VSCodium, etc.
    │   └── installer.list.chroot                  # Stage 6: Calamares + calamares-settings-debian
    ├── hooks/normal/
    │   ├── 0020-steam-and-flatpak.hook.chroot     # Stage 4: i386 multiarch, Steam, Flathub helper
    │   ├── 0030-branding.hook.chroot              # Stage 5: OS identity, Plymouth theme, COSMIC Greeter
    │   ├── 0040-calamares-fixups.hook.chroot      # Stage 6: Fix hardcoded trixie repo & brand launcher
    │   └── 0050-final-sources.hook.chroot         # Scoped deb822 *.sources for live & installed OS
    ├── bootloaders/                               # Stage 5: Branded GRUB (UEFI) & ISOLINUX (BIOS) themes
    └── includes.chroot/                           # Files copied directly into the live/installed OS
        ├── etc/apt/apt.conf.d/99-on-your-own-branding
        ├── etc/calamares/                         # Branded Calamares settings & QML slideshow
        ├── etc/skel/.config/cosmic/               # Default wallpaper for new users
        ├── usr/local/bin/install-nvidia-driver    # Optional NVIDIA driver setup helper
        ├── usr/local/sbin/oyo-apply-branding      # Reapplies /etc/os-release after base-files upgrades
        └── usr/share/plymouth/themes/on-your-own/ # Custom Plymouth boot splash
```

*(Note: `base-files.zip` in the repo root is an earlier standalone experiment and is left untouched.)*

---

## How to Rebuild

### Option A: Using Docker (works on Ubuntu, Fedora, Debian, etc.)

```bash
docker build -t oyo-builder:forky -f Dockerfile.builder .
docker run --rm --privileged \
  -v "$(pwd)/iso-builder:/work" \
  oyo-builder:forky \
  sh -c 'lb clean && lb config && lb build 2>&1 | tee build-full.log'
```

### Option B: Natively inside a Debian VM

```bash
sudo apt update
sudo apt install -y live-build curl gnupg ca-certificates
cd iso-builder
lb config
sudo lb build 2>&1 | tee build-full.log
```

The output ISO is written to `iso-builder/live-image-amd64.hybrid.iso`.
*(Live session credentials: username `user`, password `live`.)*

---

## Testing the ISO

### QEMU (BIOS)
```bash
qemu-system-x86_64 -enable-kvm -m 4096 -smp 4 -cdrom iso-builder/live-image-amd64.hybrid.iso -boot d
```
*(Omit `-enable-kvm` if running inside a VM without nested virtualization.)*

### QEMU (UEFI)
```bash
qemu-system-x86_64 -enable-kvm -m 4096 -smp 4 \
  -bios /usr/share/ovmf/OVMF.fd \
  -cdrom iso-builder/live-image-amd64.hybrid.iso -boot d
```

### VirtualBox
Create a **Debian (64-bit)** VM with **4+ GB RAM**, **2–4 CPUs**, **EFI optional**, and a **30–60 GB virtual disk** (for testing Calamares). Attach `live-image-amd64.hybrid.iso` as the optical drive and start.

---

## Optional NVIDIA Driver Setup

Intel and AMD GPUs work out of the box with open-source Mesa/Vulkan drivers. If your PC has an NVIDIA GPU, open **Install NVIDIA Driver (Optional)** from the application menu or run:

```bash
install-nvidia-driver
```

---

## Updates & Security Fixes

Because **On Your Own** is based on **Debian Testing (`forky`)**:
- **Debian Testing does not receive timely Debian Security Team updates** until it enters release freeze. Fixes normally enter `unstable` (`sid`) first and migrate into `forky` after testing delays.
- Keep your system updated regularly:
  ```bash
  sudo apt update && sudo apt upgrade
  flatpak update
  ```
- **Flatpak** (`sudo enable-flathub` if not yet enabled during build) updates apps independently of Debian.
- **Persistent branding:** `/etc/apt/apt.conf.d/99-on-your-own-branding` automatically re-runs `/usr/local/sbin/oyo-apply-branding` after Debian updates `base-files`, so `/etc/os-release` stays **On Your Own**.
- Once `forky` becomes **Debian 14 Stable**, add `forky-security` and `forky-updates` to `/etc/apt/sources.list` for full Debian Security Team support.
- Periodically rebuild the ISO with `lb build` so fresh installs start up to date.

---

## Verified Build Output (Dec 24, 2026)

- **File:** `iso-builder/out/on-your-own-1.0-amd64.iso` (`2.8 GB`, hybrid BIOS + UEFI)
- **SHA-256:** `060785565b1b46a34de4752170c03dac8824f024f037e3afeae144ba9e63dc2a`
- **Kernel:** `linux-image-amd64 7.3.9-1` (`7.3.9+deb14-amd64`)
- **Stage 1 baseline ISO:** `iso-builder/out/stage1-base.iso` (`421 MB`)

### Known Minor Notes
- **Duplicate APT source warning:** `live-build` leaves temporary `cosmic-debian.list` and `vscodium.list` copies alongside our scoped deb822 `cosmic-debian.sources` and `vscodium.sources` files in `/etc/apt/sources.list.d/`. This is harmless and only prints a `configured multiple times` warning on `apt update`. To silence it on a live/installed system:
  ```bash
  sudo rm -f /etc/apt/sources.list.d/cosmic-debian.list /etc/apt/sources.list.d/vscodium.list
  ```
- **UEFI GRUB menu entry label:** The header and splash image show **On Your Own Live**, while the default menu item label still reads `Live system (amd64)` (BIOS ISOLINUX shows `On Your Own Live (amd64)`).
- **Recommended interactive verification:** This build was tested in headless QEMU software emulation (no `/dev/kvm` in the build VM), which verified the BIOS/UEFI boot menus, custom Plymouth splash, SquashFS mount, and `systemd` handoff. Before daily use, test interactive COSMIC Greeter login (`user` / `live`), Wayland graphics, audio, Steam bootstrap, and a full Calamares install on a **virtual** disk in VirtualBox or QEMU with KVM on your own PC.

