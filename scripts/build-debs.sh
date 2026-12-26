#!/usr/bin/env bash
# Build versioned On Your Own .deb packages from packages-src/.
# Usage: scripts/build-debs.sh <version> [output-dir]
# Example: scripts/build-debs.sh 1.6.0-1 iso-builder/config/packages.chroot
set -euo pipefail

RAW_VER="${1:-1.6.0-1}"
OUT_DIR="${2:-build/debs}"

# Strip optional leading 'v' from git tags (e.g. v1.6.0 -> 1.6.0-1)
RAW_VER="${RAW_VER#v}"
case "$RAW_VER" in
    *-*) DEB_VER="$RAW_VER" ;;
    *)   DEB_VER="${RAW_VER}-1" ;;
esac
UPSTREAM_VER="${DEB_VER%%-*}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC_ROOT="$REPO_ROOT/packages-src"
STAGE_ROOT="$(mktemp -d /tmp/oyo-deb-stage-XXXXXX)"
trap 'rm -rf "$STAGE_ROOT"' EXIT

mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

echo "I: Building On Your Own .deb packages version=$DEB_VER (upstream=$UPSTREAM_VER) -> $OUT_DIR"

build_pkg() {
    local pkg="$1"
    local depends="$2"
    local short_desc="$3"
    local long_desc="$4"
    local postinst="${5:-}"

    local pdir="$STAGE_ROOT/$pkg"
    mkdir -p "$pdir/DEBIAN"
    cp -a "$SRC_ROOT/$pkg/." "$pdir/"
    # Clean any stray bytecode
    find "$pdir" -name '__pycache__' -exec rm -rf {} + 2>/dev/null || true
    find "$pdir" -name '*.pyc' -delete 2>/dev/null || true

    # Dynamic version stamping for on-your-own-branding
    if [ "$pkg" = "on-your-own-branding" ]; then
        mkdir -p "$pdir/usr/share/on-your-own"
        printf '%s\n' "$UPSTREAM_VER" > "$pdir/usr/share/on-your-own/version"
        if [ -f "$pdir/etc/calamares/branding/on-your-own/branding.desc" ]; then
            sed -i -E \
                "s/^( *version: *).*/\1${UPSTREAM_VER}/; \
                 s/^( *shortVersion: *).*/\1${UPSTREAM_VER}/; \
                 s/^( *versionedName: *).*/\1On Your Own ${UPSTREAM_VER} (forky)/; \
                 s/^( *shortVersionedName: *).*/\1On Your Own ${UPSTREAM_VER}/" \
                "$pdir/etc/calamares/branding/on-your-own/branding.desc"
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
Maintainer: On Your Own Project <archive@on-your-own.invalid>
Homepage: https://github.com/bajai7457-ux/on-my-own
Depends: ${depends}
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

build_pkg \
    "on-your-own-archive-keyring" \
    "apt (>= 2.0)" \
    "Signed APT archive keyring and repository for On Your Own" \
    "Installs the public GPG archive signing key and deb822 APT source for On Your Own updates on GitHub Pages."

build_pkg \
    "on-your-own-scripts" \
    "python3, python3-gi, gir1.2-gtk-3.0, desktop-file-utils, libnotify-bin, curl" \
    "Helper scripts, Welcome app, and Proton Windows integration for On Your Own" \
    "Provides oyo-run-exe, oyo-windows-apps, the Welcome app, GPU/NVIDIA helpers, desktop manager, VLC launcher, and offline installer readiness check. Never modifies files under /home." \
    '#!/bin/sh
set -e
ln -sf /usr/local/bin/oyo-manage-desktop /usr/bin/oyo-manage-desktop
ln -sf /usr/local/bin/oyo-switch-desktop /usr/bin/oyo-switch-desktop
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database -q /usr/share/applications || true
fi
exit 0'

build_pkg \
    "on-your-own-settings" \
    "on-your-own-scripts (>= ${DEB_VER})" \
    "Default desktop and system settings for On Your Own (COSMIC)" \
    "Provides /etc/skel defaults (including Super tap for App Library and Super+Space for Launcher), GTK defaults, and system drop-ins. All /etc files are conffiles and upgrades never overwrite user settings in /home."

build_pkg \
    "on-your-own-branding" \
    "base-files" \
    "OS branding, wallpapers, icons, Plymouth, and Calamares theme for On Your Own" \
    "Provides On Your Own logos, wallpapers, Plymouth splash, Calamares theme, and /usr/local/sbin/oyo-apply-branding (persisted across base-files upgrades)." \
    '#!/bin/sh
set -e
if [ -x /usr/local/sbin/oyo-apply-branding ]; then
    /usr/local/sbin/oyo-apply-branding || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1 && [ -d /usr/share/icons/hicolor ]; then
    gtk-update-icon-cache -q -f /usr/share/icons/hicolor || true
fi
if [ -x /usr/local/sbin/oyo-sync-greeter-bg ]; then
    /usr/local/sbin/oyo-sync-greeter-bg || true
fi
exit 0'

# Build meta package
META_DIR="$STAGE_ROOT/on-your-own-meta"
mkdir -p "$META_DIR/DEBIAN"
cat <<EOF > "$META_DIR/DEBIAN/control"
Package: on-your-own-meta
Version: ${DEB_VER}
Section: metapackages
Priority: optional
Architecture: all
Maintainer: On Your Own Project <archive@on-your-own.invalid>
Homepage: https://github.com/bajai7457-ux/on-my-own
Depends: on-your-own-archive-keyring (= ${DEB_VER}), on-your-own-scripts (= ${DEB_VER}), on-your-own-settings (= ${DEB_VER}), on-your-own-branding (= ${DEB_VER})
Description: On Your Own Linux distribution packages (meta package)
 Keeps all On Your Own scripts, default settings, branding, and APT archive keyring synchronized and updated via apt.
EOF
dpkg-deb --root-owner-group --build "$META_DIR" "$OUT_DIR/on-your-own-meta_${DEB_VER}_all.deb"
echo "I: Built $OUT_DIR/on-your-own-meta_${DEB_VER}_all.deb"
