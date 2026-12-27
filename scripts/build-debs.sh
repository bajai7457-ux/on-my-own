#!/usr/bin/env bash
# Build versioned AjaiCore .deb packages + transitional on-your-own-* packages from packages-src/.
# Usage: scripts/build-debs.sh <version> [output-dir]
# Example: scripts/build-debs.sh 1.7.0-2 build/debs
set -euo pipefail

RAW_VER="${1:-1.7.0-3}"
OUT_DIR="${2:-build/debs}"

# Strip optional leading 'v' from git tags (e.g. v1.7 -> 1.7.0-3)
RAW_VER="${RAW_VER#v}"
case "$RAW_VER" in
    *-*) DEB_VER="$RAW_VER" ;;
    *.*.*) DEB_VER="${RAW_VER}-1" ;;
    *.*) DEB_VER="${RAW_VER}.0-1" ;;
    *)   DEB_VER="${RAW_VER}-1" ;;
esac
UPSTREAM_VER="${DEB_VER%%-*}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC_ROOT="$REPO_ROOT/packages-src"
STAGE_ROOT="$(mktemp -d /tmp/ajaicore-deb-stage-XXXXXX)"
trap 'rm -rf "$STAGE_ROOT"' EXIT

mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

echo "I: Building AjaiCore .deb packages + transitional packages version=$DEB_VER (upstream=$UPSTREAM_VER) -> $OUT_DIR"

build_pkg() {
    local pkg="$1"
    local old_pkg="$2"
    local depends="$3"
    local short_desc="$4"
    local long_desc="$5"
    local postinst="${6:-}"

    local pdir="$STAGE_ROOT/$pkg"
    mkdir -p "$pdir/DEBIAN"
    cp -a "$SRC_ROOT/$pkg/." "$pdir/"
    # Clean any stray bytecode
    find "$pdir" -name '__pycache__' -exec rm -rf {} + 2>/dev/null || true
    find "$pdir" -name '*.pyc' -delete 2>/dev/null || true

    # Dynamic version stamping for ajaicore-branding
    if [ "$pkg" = "ajaicore-branding" ]; then
        mkdir -p "$pdir/usr/share/ajaicore"
        printf '%s\n' "$UPSTREAM_VER" > "$pdir/usr/share/ajaicore/version"
        if [ -f "$pdir/etc/calamares/branding/ajaicore/branding.desc" ]; then
            sed -i -E \
                "s/^( *version: *).*/\1${UPSTREAM_VER}/; \
                 s/^( *shortVersion: *).*/\1${UPSTREAM_VER}/; \
                 s/^( *versionedName: *).*/\1AjaiCore ${UPSTREAM_VER} (forky)/; \
                 s/^( *shortVersionedName: *).*/\1AjaiCore ${UPSTREAM_VER}/" \
                "$pdir/etc/calamares/branding/ajaicore/branding.desc"
        fi
    fi

    # Normalize permissions
    find "$pdir" -type d -exec chmod 0755 {} +
    for d in "$pdir/usr/local/bin" "$pdir/usr/local/sbin" "$pdir/usr/lib/systemd/user-environment-generators"; do
        if [ -d "$d" ]; then
            find "$d" -maxdepth 1 -type f -exec chmod 0755 {} +
        fi
    done

    # Mark EVERY /etc file as a dpkg conffile so upgrades NEVER overwrite user/admin edits!
    if [ -d "$pdir/etc" ]; then
        (cd "$pdir" && find etc -type f | sort | sed 's|^|/|') > "$pdir/DEBIAN/conffiles"
    fi

    cat <<EOF > "$pdir/DEBIAN/control"
Package: ${pkg}
Version: ${DEB_VER}
Section: admin
Priority: optional
Architecture: all
Maintainer: AjaiCore Project <archive@on-your-own.invalid>
Homepage: https://github.com/bajai7457-ux/on-my-own
Depends: ${depends}
Replaces: ${old_pkg} (<< ${DEB_VER}~)
Breaks: ${old_pkg} (<< ${DEB_VER}~)
Provides: ${old_pkg}
Description: ${short_desc}
 ${long_desc}
EOF

    if [ -n "$postinst" ]; then
        printf '%s\n' "$postinst" > "$pdir/DEBIAN/postinst"
        chmod 0755 "$pdir/DEBIAN/postinst"
    fi

    local out_deb="$OUT_DIR/${pkg}_${DEB_VER}_all.deb"
    dpkg-deb --root-owner-group --build "$pdir" "$out_deb"
    echo "I: Built $out_deb ($(stat -c '%s' "$out_deb") bytes)"
}

build_transitional() {
    local old_pkg="$1"
    local new_pkg="$2"
    local tdir="$STAGE_ROOT/trans_${old_pkg}"
    mkdir -p "$tdir/DEBIAN"
    cat <<EOF > "$tdir/DEBIAN/control"
Package: ${old_pkg}
Version: ${DEB_VER}
Section: oldlibs
Priority: optional
Architecture: all
Maintainer: AjaiCore Project <archive@on-your-own.invalid>
Homepage: https://github.com/bajai7457-ux/on-my-own
Depends: ${new_pkg} (= ${DEB_VER})
Description: Transitional package (${old_pkg} -> ${new_pkg})
 This empty transitional package upgrades existing On Your Own installs
 cleanly to AjaiCore (${new_pkg}). It can be safely removed after upgrading.
EOF
    local out_deb="$OUT_DIR/${old_pkg}_${DEB_VER}_all.deb"
    dpkg-deb --root-owner-group --build "$tdir" "$out_deb"
    echo "I: Built transitional $out_deb ($(stat -c '%s' "$out_deb") bytes)"
}

build_pkg \
    "ajaicore-archive-keyring" \
    "on-your-own-archive-keyring" \
    "apt (>= 2.0)" \
    "Signed APT archive keyring and repository for AjaiCore" \
    "Installs the public GPG archive signing key and deb822 APT source for AjaiCore updates on GitHub Pages. Preserves existing keyring/source paths for seamless upgrades." \
    '#!/bin/sh
set -e
if [ -f /etc/apt/keyrings/on-your-own-archive-keyring.gpg ]; then
    ln -sf /etc/apt/keyrings/on-your-own-archive-keyring.gpg /etc/apt/keyrings/ajaicore-archive-keyring.gpg
fi
exit 0'

build_pkg \
    "ajaicore-scripts" \
    "on-your-own-scripts" \
    "python3, python3-gi, gir1.2-gtk-3.0, desktop-file-utils, libnotify-bin, curl" \
    "Helper scripts, Welcome app, and Proton Windows integration for AjaiCore" \
    "Provides ajaicore-run-exe, ajaicore-windows-apps, the Welcome app, GPU/NVIDIA helpers, desktop switcher, VLC launcher, and offline installer check. Keeps backward-compatible oyo-* symlinks and never touches user files or Proton prefixes under /home." \
    '#!/bin/sh
set -e
# Backward-compatible symlinks so existing shortcuts, scripts, and Windows app entries keep working
ln -sf /usr/local/bin/ajaicore-welcome /usr/local/bin/on-your-own-welcome
for s in check-install-ready gaming-check gpu-info manage-desktop run-exe switch-desktop vlc-launch windows-apps; do
    ln -sf "/usr/local/bin/ajaicore-${s}" "/usr/local/bin/oyo-${s}"
done
ln -sf /usr/local/sbin/ajaicore-sync-greeter-bg /usr/local/sbin/oyo-sync-greeter-bg
# Ensure desktop manager and Switch Desktop work under sudo secure_path on Debian forky
ln -sf /usr/local/bin/ajaicore-manage-desktop /usr/bin/ajaicore-manage-desktop
ln -sf /usr/local/bin/ajaicore-manage-desktop /usr/bin/oyo-manage-desktop
ln -sf /usr/local/bin/ajaicore-switch-desktop /usr/bin/ajaicore-switch-desktop
ln -sf /usr/local/bin/ajaicore-switch-desktop /usr/bin/oyo-switch-desktop
# Repair already-broken Proton Windows app launchers in place for existing users (as each user)
if [ -x /usr/local/bin/ajaicore-windows-apps ] && command -v getent >/dev/null 2>&1; then
    getent passwd | awk -F: '\''$3 >= 1000 && $3 < 65534 && $6 ~ "^/home/" {print $1 "\t" $6}'\'' | while IFS="$(printf '\''\t'\'')" read -r u h; do
        [ -d "$h" ] || continue
        has_win=0
        for p in "$h/.local/share/applications"/oyo-win-*.desktop "$h/.local/share/applications"/ajaicore-win-*.desktop "$h/.local/share/on-your-own/windows-apps"/*.json; do
            if [ -e "$p" ]; then
                has_win=1
                break
            fi
        done
        if [ "$has_win" -eq 1 ]; then
            if command -v runuser >/dev/null 2>&1; then
                runuser -u "$u" -- env HOME="$h" XDG_DATA_HOME="$h/.local/share" /usr/local/bin/ajaicore-windows-apps repair --quiet || true
            else
                su -s /bin/sh "$u" -c "HOME='\''$h'\'' XDG_DATA_HOME='\''$h/.local/share'\'' /usr/local/bin/ajaicore-windows-apps repair --quiet" || true
            fi
        fi
    done
fi
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database -q /usr/share/applications || true
fi
if command -v update-mime-database >/dev/null 2>&1; then
    update-mime-database /usr/share/mime || true
fi
exit 0'

build_pkg \
    "ajaicore-settings" \
    "on-your-own-settings" \
    "ajaicore-scripts (>= ${DEB_VER})" \
    "Default desktop and system settings for AjaiCore (COSMIC)" \
    "Provides /etc/skel defaults (including Super tap for App Library and Super+Space for Launcher), GTK defaults, and system drop-ins. All /etc files are conffiles and upgrades never overwrite user settings in /home." \
    '#!/bin/sh
set -e
# Clean up superseded old-named drop-ins that would duplicate Welcome autostart for new users
if [ -f /etc/skel/.config/autostart/on-your-own-welcome.desktop ] && [ -f /etc/skel/.config/autostart/ajaicore-welcome.desktop ]; then
    rm -f /etc/skel/.config/autostart/on-your-own-welcome.desktop || true
fi
if [ -f /etc/systemd/system/cosmic-greeter-daemon.service.d/10-oyo-wallpaper.conf ] && [ -f /etc/systemd/system/cosmic-greeter-daemon.service.d/10-ajaicore-wallpaper.conf ]; then
    rm -f /etc/systemd/system/cosmic-greeter-daemon.service.d/10-oyo-wallpaper.conf || true
fi
exit 0'

build_pkg \
    "ajaicore-branding" \
    "on-your-own-branding" \
    "base-files" \
    "OS branding, wallpapers, icons, Plymouth, and Calamares theme for AjaiCore" \
    "Provides AjaiCore logos, wallpapers, Plymouth splash, Calamares theme, and /usr/local/sbin/ajaicore-apply-branding (persisted across base-files upgrades). Keeps compatibility symlinks for existing wallpaper and icon references." \
    '#!/bin/sh
set -e
ln -sf /usr/local/sbin/ajaicore-apply-branding /usr/local/sbin/oyo-apply-branding
if [ ! -e /usr/share/backgrounds/on-your-own ]; then
    ln -s /usr/share/backgrounds/ajaicore /usr/share/backgrounds/on-your-own
fi
for sz in 64x64 128x128 256x256 512x512; do
    if [ -f "/usr/share/icons/hicolor/${sz}/apps/ajaicore.png" ]; then
        ln -sf "/usr/share/icons/hicolor/${sz}/apps/ajaicore.png" "/usr/share/icons/hicolor/${sz}/apps/on-your-own.png"
    fi
done
if [ -f /usr/share/pixmaps/ajaicore-logo.png ]; then
    ln -sf /usr/share/pixmaps/ajaicore-logo.png /usr/share/pixmaps/on-your-own-logo.png
fi
if [ -x /usr/local/sbin/ajaicore-apply-branding ]; then
    /usr/local/sbin/ajaicore-apply-branding || true
fi
# Update default hostname ONLY if still unset/default ("debian" or "on-your-own")
if [ -f /etc/hostname ]; then
    CUR_HN="$(tr -d "[:space:]" < /etc/hostname)"
    if [ "$CUR_HN" = "debian" ] || [ "$CUR_HN" = "on-your-own" ]; then
        printf "ajaicore\n" > /etc/hostname
        if [ -f /etc/hosts ]; then
            sed -i "s/^127\.0\.1\.1[[:space:]]\+\(debian\|on-your-own\)\$/127.0.1.1\tajaicore/" /etc/hosts || true
        fi
    fi
fi
if command -v plymouth-set-default-theme >/dev/null 2>&1 && [ -f /usr/share/plymouth/themes/ajaicore/ajaicore.plymouth ]; then
    CUR_PLY="$(plymouth-set-default-theme 2>/dev/null || true)"
    if [ -z "$CUR_PLY" ] || [ "$CUR_PLY" = "on-your-own" ]; then
        plymouth-set-default-theme ajaicore || true
    fi
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1 && [ -d /usr/share/icons/hicolor ]; then
    gtk-update-icon-cache -q -f /usr/share/icons/hicolor || true
fi
if [ -x /usr/local/sbin/ajaicore-sync-greeter-bg ]; then
    /usr/local/sbin/ajaicore-sync-greeter-bg || true
fi
exit 0'

# Build new canonical meta package
META_DIR="$STAGE_ROOT/ajaicore-meta"
mkdir -p "$META_DIR/DEBIAN"
cat <<EOF > "$META_DIR/DEBIAN/control"
Package: ajaicore-meta
Version: ${DEB_VER}
Section: metapackages
Priority: optional
Architecture: all
Maintainer: AjaiCore Project <archive@on-your-own.invalid>
Homepage: https://github.com/bajai7457-ux/on-my-own
Depends: ajaicore-archive-keyring (= ${DEB_VER}), ajaicore-scripts (= ${DEB_VER}), ajaicore-settings (= ${DEB_VER}), ajaicore-branding (= ${DEB_VER})
Replaces: on-your-own-meta (<< ${DEB_VER}~)
Breaks: on-your-own-meta (<< ${DEB_VER}~)
Description: AjaiCore Linux distribution packages (meta package)
 Keeps all AjaiCore scripts, default settings, branding, and APT archive keyring synchronized and updated via apt.
EOF
dpkg-deb --root-owner-group --build "$META_DIR" "$OUT_DIR/ajaicore-meta_${DEB_VER}_all.deb"
echo "I: Built $OUT_DIR/ajaicore-meta_${DEB_VER}_all.deb"

# Build transitional dummy packages so "sudo apt update && sudo apt full-upgrade" transitions seamlessly
build_transitional "on-your-own-archive-keyring" "ajaicore-archive-keyring"
build_transitional "on-your-own-scripts"         "ajaicore-scripts"
build_transitional "on-your-own-settings"        "ajaicore-settings"
build_transitional "on-your-own-branding"        "ajaicore-branding"
build_transitional "on-your-own-meta"            "ajaicore-meta"
