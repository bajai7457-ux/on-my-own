# On Your Own Linux 1.1

A custom, beginner-friendly, all-round **Debian Testing (`forky`, amd64)** live & installable Linux distribution featuring the **COSMIC desktop environment**, built reproducibly with **`live-build`**.

> **Safety Warning:** Always test newly built `.iso` images inside **QEMU** or **VirtualBox** first. Flashing an ISO to a USB drive or running the Calamares installer on a physical disk will **permanently erase all data** on the selected drive.

---

## What’s Included (1.1)

- **Base & Boot:** Debian Testing (`forky`, `amd64`), Linux kernel `7.3.9+deb14-amd64`, hybrid **BIOS + UEFI** boot (`xz` SquashFS under **4 GiB** for FAT32 compatibility)
- **System Protection & Extras:** **Timeshift** (`26.11.1`), **Déjà Dup** (`50.2`), **UFW** firewall (enabled by default: deny incoming / allow outgoing) + **GUFW**, **Flatpak** (`1.18.6`) with Flathub (+ `enable-flathub` helper)
- **Desktop & Login:** **COSMIC Epoch 1.12.0** + **COSMIC Greeter** (via unofficial [`lcheylus/cosmic-debian`](https://github.com/lcheylus/cosmic-debian)), PipeWire audio, Bluetooth
- **Hardware & Drivers:** Open-source Intel/AMD Mesa/Vulkan/VA-API (`amd64` + `i386`), CPU microcode (`intel-microcode`, `amd64-microcode`), extra Wi-Fi/audio/GPU firmware (`firmware-sof-signed`, `firmware-brcm80211`, `firmware-intel-graphics`, `firmware-intel-sound`, `firmware-intel-misc`, `firmware-mediatek`, `firmware-libertas`, `firmware-zd1211`, `firmware-nvidia-graphics`, `firmware-cirrus`), plus optional **NVIDIA** helper (`install-nvidia-driver`)
- **Daily Apps:** **Firefox ESR**, **LibreOffice**, **VLC**, **Papers** (PDF viewer — replaces removed `evince` in `forky`), **COSMIC Viewer**, **File Roller** (+ `zip`, `unzip`, `p7zip-full`, `unrar-free`)
- **Programming:** **Git**, **Python 3.14** (`pip` + `venv`), **`build-essential`**, **VSCodium**, **Podman** + `podman-compose`
- **Gaming:** **Steam** (`steam-installer` + `i386` Mesa/Vulkan), **Lutris**, **GameMode** (`amd64` + `i386`), **MangoHud** (`amd64` + `i386` + `mangohudctl`)
- **Creative Suite:** **GIMP**, **Inkscape**, **Kdenlive**, **OBS Studio**, **Audacity**
- **Branding & Welcome App:** Custom **On Your Own** identity (persisted across `base-files` upgrades), logo, **3 curated wallpapers** (`aurora-night.jpg`, `dawn-ridge.jpg`, `ocean-contours.jpg`), COSMIC Dark + cyan accent & GTK3/4 dark theme, Plymouth boot splash, branded BIOS & UEFI menus (normal + fail-safe), and a **GTK3 Welcome App** (`on-your-own-welcome`) that lets users choose extra apps/drivers to install
- **Installer:** **Calamares `3.4.3`** (`calamares-settings-debian 14.0.2`, patched for `forky` instead of hardcoded `trixie`)

---

## COSMIC & Third-Party Source Risks

As of December 2026, Debian's official [COSMIC Team](https://wiki.debian.org/Teams/CosmicTeam) is still packaging COSMIC for `forky`, so the full desktop uses an **unofficial signed APT repository**:
- **COSMIC:** [`lcheylus/cosmic-debian`](https://github.com/lcheylus/cosmic-debian) (`forky main`, `amd64`) — key `3D82C9D6E031C515DE419728633BAEF91160FC31`
- **VSCodium:** `https://download.vscodium.com/debs` (`vscodium main`, `amd64`) — key `1302DE60231889FE1EBACADC54678CF75A278D9C`

Risks: third-party supply-chain trust, possible breakage during `forky` library transitions, delayed security fixes compared to official Debian repos, and future migration when official COSMIC lands in Debian.

---

## Cloud Build & Simulation (GitHub Actions)

This repository includes [`.github/workflows/build-and-simulate.yml`](.github/workflows/build-and-simulate.yml), which builds **On Your Own 1.1** in Docker, checks integrity and the 4 GiB SquashFS limit, runs a **QEMU UEFI boot simulation** (with KVM when available on GitHub runners), records an `.mp4` video, and uploads the video + SHA-256 + build log as workflow artifacts.

Trigger it anytime from **GitHub → Actions → Build & Simulate On Your Own ISO → Run workflow**.

---

## Local Rebuild

### Docker
```bash
docker build -t oyo-builder:forky -f Dockerfile.builder .
docker run --rm --privileged \
  -v "$(pwd)/iso-builder:/work" \
  oyo-builder:forky \
  sh -c 'lb clean && lb config && lb build 2>&1 | tee build-1.1.log'
```

### Debian VM
```bash
sudo apt update && sudo apt install -y live-build curl gnupg ca-certificates
cd iso-builder
lb config
sudo lb build 2>&1 | tee build-1.1.log
```

---

## Testing the ISO

```bash
# BIOS
qemu-system-x86_64 -enable-kvm -m 4096 -smp 4 -vga virtio \
  -cdrom iso-builder/out/on-your-own-1.1-amd64.iso -boot d

# UEFI
qemu-system-x86_64 -enable-kvm -m 4096 -smp 4 -vga virtio \
  -bios /usr/share/ovmf/OVMF.fd \
  -cdrom iso-builder/out/on-your-own-1.1-amd64.iso -boot d
```
*(Omit `-enable-kvm` inside a VM without nested virtualization. Live credentials: `user` / `live`.)*

---

## Verified Build Output (1.1 — Dec 24, 2026)

- **ISO:** `iso-builder/out/on-your-own-1.1-amd64.iso` (**`3.8 GB`** / `3,981,279,232` bytes)
- **SquashFS (`xz`):** **`3.5 GB`** / `3,740,237,824` bytes (**under 4 GiB FAT32 limit**)
- **Initramfs (`xz`):** **`199 MB`** (full hardware compatibility kept)
- **SHA-256:** `248f8eff0e1535c7ac9484495827a6df538215146417764387eeb63a1206df78`
- **Packages:** `2,192` packages installed; `/etc/apt/sources.list.d/` inside SquashFS contains **only** clean deb822 `cosmic-debian.sources` and `vscodium.sources`
- **Boot menus:** Both normal and fail-safe BIOS & UEFI entries branded as **`On Your Own Live (amd64)`**
- **Boot simulation video:** `iso-builder/out/on-your-own-1.1-boot-simulation.mp4`

---

## Updates & Security Fixes

- **Debian Testing (`forky`)** does not receive timely Debian Security Team updates until release freeze.
- Update regularly with:
  ```bash
  sudo apt update && sudo apt upgrade
  flatpak update
  ```
- **Branding** persists across `base-files` updates via `/etc/apt/apt.conf.d/99-on-your-own-branding` -> `/usr/local/sbin/oyo-apply-branding`.
- **Optional NVIDIA:** Run `install-nvidia-driver` or select it inside **On Your Own Welcome**.
- Once `forky` becomes Debian 14 Stable, add `forky-security` and `forky-updates` to `/etc/apt/sources.list`.
