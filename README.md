# On Your Own Linux 1.6.0

A custom, beginner-friendly, gaming-ready **Debian Testing (`forky`, amd64)** live & installable Linux distribution featuring **Super-key App Library**, **signed APT terminal updates (GitHub Pages)**, **automatic Proton Windows app shortcuts & uninstall**, **offline UEFI & BIOS Calamares installation**, the **COSMIC desktop (`1.12.0`)**, **64-bit & 32-bit Mesa/Vulkan gaming stack**, **Steam + GameMode + MangoHud + `steam-devices` + `umu-launcher 1.4.4`**, **WhiteSur GTK + Inter/JetBrains Mono + Aqua-inspired COSMIC styling**, **Brave Browser (sole default browser)**, and **`live-build`**.

> **Public Download (no login required):** [GitHub Releases — Latest (`v1.6.0`)](https://github.com/bajai7457-ux/on-my-own/releases/latest)
> *(Because GitHub Releases limits individual files to 2 GiB, download all `on-your-own-1.6.0-amd64.iso.part-*` files + `.sha256` and combine them using the instructions on the Release page.)*

> **Safety Warning:** Always test newly built `.iso` images inside **QEMU** or **VirtualBox** first. Flashing an ISO to a USB drive or running the Calamares installer on a physical disk will **permanently erase all data** on the selected drive.

---

## New in 1.6.0

- **Super (Windows) key tap opens COSMIC App Library:** Bound bare `(modifiers: [Super])` to `System(AppLibrary)` in `/etc/skel/.config/cosmic/com.system76.CosmicSettings.Shortcuts/v1/custom` (live and new users). `Super+Space` still opens the Launcher and all other `Super+key` shortcuts still work.
- **Updates through the terminal (signed APT repository on GitHub Pages):** All On Your Own files are packaged as versioned `.deb` packages (`on-your-own-archive-keyring`, `on-your-own-scripts`, `on-your-own-settings`, `on-your-own-branding`, `on-your-own-meta`). Tag pushes (`v*`) sign and publish the repo to `https://bajai7457-ux.github.io/on-my-own/` via GitHub Actions using the private key in GitHub Secret `OYO_APT_GPG_PRIVATE_KEY`. All `/etc` files are `dpkg` conffiles and `postinst` never touches `/home/*`, so updates never overwrite user settings.
  - **One-time setup for existing installs (`v1.5.1` or earlier):**
    ```bash
    sudo mkdir -p /etc/apt/keyrings && sudo curl -fsSL https://bajai7457-ux.github.io/on-my-own/on-your-own-archive-keyring.gpg -o /etc/apt/keyrings/on-your-own-archive-keyring.gpg && sudo curl -fsSL https://bajai7457-ux.github.io/on-my-own/on-your-own.sources -o /etc/apt/sources.list.d/on-your-own.sources && sudo apt update && sudo apt install -y on-your-own-meta
    ```
- **Windows programs installed via Proton (`oyo-windows-apps` + `oyo-run-exe --prefix`):** After an installer finishes, newly created Start Menu/Desktop `.lnk` shortcuts are scanned (with `Program Files` fallback), icons are extracted directly from the PE `.exe` or `.ico`, uninstallers/help files/docs/updaters are skipped, and a `.desktop` entry is added to Applications launching with the **exact same Proton prefix**. Includes right-click **Uninstall**, a **Windows Apps** button in the Welcome app, and `oyo-windows-apps uninstall <id>`.

## Fixed in 1.5.1 (Offline Installation — UEFI & BIOS)

- **Local flat APT repository on the ISO root (`/oyo-apt`, 0 bytes added to SquashFS):** Includes `grub-efi`, `grub-efi-amd64`, `grub-efi-amd64-bin`, `grub-efi-amd64-signed`, `grub-efi-amd64-unsigned`, `shim-signed`, `shim-signed-common`, `shim-unsigned`, `shim-helpers-amd64-signed`, `efibootmgr`, `grub-pc`, `grub-pc-bin`, `grub2-common`, `grub-common`, and all recursive transitive dependencies (SHA-256 verified against `forky/main amd64`).
- **Offline `calamares-bootloader-config` & `calamares-sources-media`:** Removed Debian's hardcoded `trixie` source and network-only `apt-get install`; bootloader packages install strictly from `file:<medium>/oyo-apt ./` when offline, with zero DNS hangs.
- **Kept UEFI fallback boot fix:** Preserved `grub-install --removable --no-nvram --force` and `EFI/BOOT/grub.cfg` generation for fresh UEFI variables / NVRAM-less systems.
- **Pre-partition safety check (`/usr/local/bin/oyo-check-install-ready`):** Wraps `/usr/bin/calamares-install-debian` so if both the offline repo and internet are unavailable, installation stops with a clear warning dialog **before** partitioning touches any disk.

## New in 1.5 (Gaming Out of the Box)

- **Multiarch `i386` + `contrib`, `non-free`, `non-free-firmware`** enabled on both live and installed systems.
- **Full 64-bit & 32-bit gaming stack:** `mesa-vulkan-drivers` (+`:i386`), `libvulkan1` (+`:i386`), `libgl1-mesa-dri` (+`:i386`), `libglx-mesa0` (+`:i386`), `mesa-va-drivers` (+`:i386`), `libva2` (+`:i386`), graphics firmware, `steam-installer`, `steam-devices` (controller udev rules), `gamemode` + `libgamemode0:i386` + `libgamemodeauto0:i386`, `mangohud` + `mangohud:i386`, `vulkan-tools`, `mesa-utils`, `pciutils`, `mokutil`, and `umu-launcher 1.4.4` (direct `.exe` → Proton).
- **Proton-managed DXVK & VKD3D-Proton:** No separate system-wide `dxvk` package is installed; Steam Proton and `umu-run` bundle their own tested DXVK (DirectX 8–11) and VKD3D-Proton (DirectX 12).
- **GPU detection, optional NVIDIA (+ 32-bit), Secure Boot guide & safe undo:** New **Graphics & GPU Drivers** card in the Welcome app powered by `/usr/local/bin/oyo-gpu-info`. Offers `install-nvidia-driver` (64-bit + `nvidia-driver-libs:i386` + `nvidia-vulkan-icd:i386`) with step-by-step **Secure Boot MOK** instructions and a safe **`remove-nvidia-driver`** undo script (guarded against touching COSMIC or Mesa).
- **Heroic Games Launcher (Epic & GOG)** featured at the top of the Welcome app's Gaming Extras card, plus a **Gaming Check** button running `/usr/local/bin/oyo-gaming-check` for real-hardware verification.
- **Anti-cheat note:** Kernel-level Windows anti-cheat games (e.g., *Valorant*, *Fortnite*, *Destiny 2*, *Call of Duty: Warzone/BO6*, *PUBG*, *Apex Legends* on Linux, *Rainbow Six Siege*, *Escape from Tarkov*) generally do **not** run on Linux/Proton.

## New in 1.4

- **Built-in Mac-like look (openly licensed, no Apple logos/wallpapers):** Added `fonts-inter`, `fonts-jetbrains-mono`, `WhiteSur-Light` / `WhiteSur-Dark` GTK themes (MIT, installed via `0700-look-power.hook.chroot` with `--shell -i simple`), `Inter` as COSMIC system font, `JetBrains Mono` in COSMIC Terminal, and `Super+Space` for the COSMIC Launcher. Keeps the COSMIC dock (no Plank/Ulauncher), **Papirus-Dark** icons, and the original Aqua wave wallpaper.
- **Power & battery backend:** Added `power-profiles-daemon` and `upower` in `config/package-lists/custom.list.chroot` (enabled at boot, checked for zero conflicting power tools). *Acer battery 0% diagnosis still awaits `/sys/class/power_supply` and `upower -d` output.*
- **Firefox removed out of the box:** Removed `firefox-esr`; **Brave Browser** (official APT repo) is the default browser. *Legal note: Review Brave's [Terms of Use](https://brave.com/terms-of-use/) before publicly redistributing custom ISOs containing Brave.*
- **First-boot greeter wallpaper & VM fixes:** Upgraded `oyo-sync-greeter-bg` (plus `/etc/skel/.local/state/cosmic/com.system76.CosmicBackground/v1/wallpapers`) so `cosmic-greeter-daemon` displays the Aqua wave wallpaper on very first boot; added systemd user env generator `60-oyo-virtio-wgpu` for `virtio-pci` dock rendering; switched GRUB `gfxpayload=keep`.

## New in 1.3 / 1.3.1

- **Original Aqua-inspired COSMIC look:** Translucent frosted top bar, centered floating rounded bottom dock, rounded window corners, openly licensed **Papirus** icon theme (GPL-3.0), and an original Aqua glass-wave wallpaper (no Apple logos, icons, or wallpapers). *(Native right-side COSMIC window buttons retained; upstream COSMIC `1.12.0` does not support left-side window buttons, global menu bars, or dock magnification.)*
- **Add Desktop (installed systems only):** Welcome app lets installed users add or remove **KDE Plasma** or **GNOME** via `/usr/local/bin/oyo-manage-desktop` (cleanly removing session `.desktop` files without touching COSMIC/greetd) while keeping **COSMIC** and **COSMIC Greeter** default, with an 8 GiB free-space check.
- **Brave Browser (official repo, default):** Installed from Brave's official APT repo (`brave-browser-release.sources`) and configured as default browser.
- **Power profiles & upower (1.3.1):** Added `power-profiles-daemon` and `upower` with zero conflicting power tools.

## Fixed in 1.2.3

- **Calamares UEFI fallback boot (`grub>` fix):** Patched `bootloader/main.py` in `0040-calamares-fixups.hook.chroot` to run `grub-install --removable --no-nvram --force` and ensure `EFI/BOOT/grub.cfg` exists so ISO-free reboots with fresh UEFI variables boot straight to login.
- **Conditional VLC fallback:** Added `/usr/local/bin/oyo-vlc-launch` and `/usr/local/share/applications/vlc.desktop` so VLC uses X11/software decoding *only* when DRI3 is absent or `virtio-pci` has no render node.
- **GRUB 2.14 UEFI cleanup:** Removed missing `insmod efi_uga` and `insmod play` / `play` beep from `iso-builder/config/bootloaders/grub-pc/config.cfg`.
- **LibreOffice native GTK3:** Added `libreoffice-gtk3` to fix Xwayland/X11 `gen` border artifacts.
- **Welcome app titlebar contrast:** Added a styled dark `Gtk.HeaderBar` to `on-your-own-welcome`.
- **COSMIC Greeter branding:** Set `LIVE_USER_FULLNAME="On Your Own Live"` in `/etc/live/config.conf.d/on-your-own.conf` and copied wallpaper + dark theme configs into `/var/lib/cosmic-greeter/.config/cosmic/`.

## Fixed in 1.2.2

- **Fixed `UMU-Proton-11.0-2e` `protonfixes` crash in `oyo-run-exe`:** Changed default `GAMEID` from `0` to `umu-default` to prevent `IndexError: list index out of range` in `protonfixes/fix.py:193`.

## Fixed in 1.2.1

- **Fixed black screen / `xinit: connection to X server lost` loop under `cosmic-greeter` (Wayland):** Debian `live-config`'s `0140-xinit` script only skips X11 autostart for traditional display managers (`gdm3`, `sddm`, `kdm`, `lightdm`, `lxdm`, `nodm`, `slim`), not `cosmic-greeter`/`greetd`. Added `nox11autologin` to `--bootappend-live` in `iso-builder/auto/config`, and pre-created `/var/lib/live/config/xinit` (removing `/etc/profile.d/zz-live-config_xinit.sh`) in `0035-security-and-defaults.hook.chroot`.
- **5-second auto-boot timeout:** Configured `set timeout=5` in `iso-builder/config/bootloaders/grub-pc/config.cfg` (UEFI GRUB) and `timeout 50` in `iso-builder/config/bootloaders/isolinux/isolinux.cfg` (BIOS ISOLINUX).

*Workaround if booting an older `v1.2` USB:* highlight **On Your Own Live (amd64)** in GRUB, press `e`, append `nox11autologin` to the `linux` line, and press `Ctrl+X`.

---

## Direct `.exe` → Proton Launching (Added in 1.2)

Clicking any Windows `.exe` file in **COSMIC Files** (single-click opening enabled by default!) launches it directly with Proton via **`umu-launcher 1.4.4` (`umu-run`)**—no chooser dialog and no Steam client required:

- **Pure-Python official zipapp (`1.4.4`):** Bundled under `/usr/local/lib/umu/` and symlinked at `/usr/local/bin/umu-run` because upstream’s Debian 13 `.deb` binds `umu_delta.cpython-313-*.so` to Python 3.13 and requires `python3-pyzstd`, whereas Debian Testing (`forky`) ships **Python 3.14**.
- **Launcher script:** `/usr/local/bin/oyo-run-exe`
  - Works from any folder or USB drive, including paths with spaces (`realpath`, quoted args)
  - Separate Proton prefix per `.exe`: `~/.local/share/oyo-exe-prefixes/<name>-<sha256-12>`
  - Runs from the `.exe`’s own folder so it can find sibling files/DLLs
  - Available to all users and **refuses to run as root**
  - Shows a **"Preparing Proton…"** desktop notification on first-run download
  - Shows an error notification and writes timestamped logs to `~/.local/state/on-your-own/exe-launcher/` on failure
- **Desktop entry & MIME defaults:** `/usr/share/applications/oyo-proton-exe.desktop`, `/usr/share/applications/mimeapps.list`, `/etc/xdg/mimeapps.list` (Windows PE MIME types only—never native Linux ELF binaries)
- **Single-click open:** `/etc/skel/.config/cosmic/com.system76.CosmicFiles/v1/tab` (`single_click: true`). *Caveat: applies globally in COSMIC Files; upstream bug [#1712](https://github.com/pop-os/cosmic-files/issues/1712) notes `SHIFT` range-selection can open files (`Ctrl+Shift` avoids it).*

### Testing `.exe` Launching
```bash
# Dry-run checks (32-bit, 64-bit, paths with spaces, USB mount)
OYO_DRY_RUN=1 /usr/local/bin/oyo-run-exe "/media/$USER/My USB/My 32bit App/app32.exe"
OYO_DRY_RUN=1 /usr/local/bin/oyo-run-exe "/home/$USER/Downloads/My 64bit App/app64.exe"

# Real launch test (downloads SteamLinuxRuntime + UMU-Proton on first run)
/usr/local/bin/oyo-run-exe "/path/with spaces/program.exe"

# Verify root is blocked
sudo /usr/local/bin/oyo-run-exe "/path/with spaces/program.exe"

# Check MIME default
xdg-mime query default application/x-ms-dos-executable
```

---

## What’s Included

- **Base & Boot:** Debian Testing (`forky`, `amd64`), Linux kernel `7.3.9+deb14-amd64`, hybrid **BIOS + UEFI** boot (`xz` SquashFS)
- **System Protection:** **Timeshift**, **Déjà Dup**, **UFW** firewall (enabled by default: deny incoming / allow outgoing) + **GUFW**, **Flatpak** with Flathub (+ `enable-flathub`)
- **Desktop & Theme:** **COSMIC `1.12.0`** + **COSMIC Greeter** *(unofficial repo: [`lcheylus/cosmic-debian`](https://github.com/lcheylus/cosmic-debian))*, logo, 3 wallpapers (`aurora-night.jpg`, `dawn-ridge.jpg`, `ocean-contours.jpg`), COSMIC Dark + cyan accent & GTK3/4 dark theme, Plymouth boot splash, branded BIOS & UEFI menus, **On Your Own Welcome App**
- **Daily Apps:** **Firefox ESR**, **LibreOffice**, **VLC**, **Papers** (PDF), **COSMIC Viewer**, **File Roller** (+ `zip`, `unzip`, `p7zip-full`, `unrar-free`)
- **Programming:** **Git**, **Python 3.14** (`pip` + `venv`), **`build-essential`**, **VSCodium**, **Podman** + `podman-compose`
- **Gaming:** **Steam** (`i386` multiarch), **Lutris**, **GameMode** (`amd64` + `i386`), **MangoHud** (`amd64` + `i386`), **`umu-launcher 1.4.4`** + direct `.exe` launcher
- **Creative:** **GIMP**, **Inkscape**, **Kdenlive**, **OBS Studio**, **Audacity**
- **Drivers & Firmware:** Intel/AMD Mesa/Vulkan/VA-API default, CPU microcode, extended Wi-Fi/audio/GPU firmware (`firmware-sof-signed`, `firmware-brcm80211`, `firmware-intel-*`, `firmware-mediatek`, `firmware-libertas`, `firmware-zd1211`, `firmware-nvidia-graphics`, `firmware-cirrus`), optional `install-nvidia-driver` helper
- **Installer:** **Calamares `3.4.3`** (`calamares-settings-debian 14.0.2`, patched for `forky`)

---

## Automated Cloud Build, Video Simulation & Public Release

[`.github/workflows/build-and-simulate.yml`](.github/workflows/build-and-simulate.yml) automatically:
1. Builds `on-your-own-1.2.2-amd64.iso` inside `Dockerfile.builder` (`Debian Testing / forky`)
2. Checks build errors, `< 4 GiB` SquashFS limit, `nox11autologin` / `0140-xinit` fix, 5-second GRUB & ISOLINUX timeouts, `GAMEID=umu-default`, `umu-run --version`, MIME defaults, and COSMIC Files `single_click`
3. Records a **KVM-accelerated QEMU UEFI simulation MP4 video**
4. Uploads the video, checksum, and build log as workflow artifacts
5. Splits the ISO into `< 2 GiB` parts, verifies recombined SHA-256, and publishes a **public GitHub Release `v1.2.2`** accessible to everyone with no login required

---

## Local Rebuild

```bash
docker build -t oyo-builder:forky -f Dockerfile.builder .
docker run --rm --privileged -v "$(pwd)/iso-builder:/work" oyo-builder:forky \
  sh -c 'lb clean && lb config && lb build 2>&1 | tee build-1.2.2.log'
```

## Updates & Security Fixes

- **Debian Testing (`forky`)** does not receive timely Debian Security Team updates until freeze; update regularly with `sudo apt update && sudo apt upgrade` and `flatpak update`.
- Branding persists across `base-files` updates via `/etc/apt/apt.conf.d/99-on-your-own-branding` -> `/usr/local/sbin/oyo-apply-branding`.
- Once `forky` becomes Debian 14 Stable, add `forky-security` and `forky-updates` to `/etc/apt/sources.list`.
