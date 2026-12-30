#!/usr/bin/env bash
# Build unpublished candidate ajaicore-power_<ver>_all.deb (keeps OS version 1.7.0).
set -euo pipefail

DEB_VER="${1:-1.7.0-7}"
OUT_DIR="${2:-build/power-deb}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC="$REPO_ROOT/packages-src/ajaicore-power"
STAGE="$(mktemp -d /tmp/ajaicore-power-stage-XXXXXX)"
trap 'rm -rf "$STAGE"' EXIT

mkdir -p "$OUT_DIR" "$STAGE/DEBIAN"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

cp -a "$SRC/." "$STAGE/"
find "$STAGE" -name '__pycache__' -exec rm -rf {} + 2>/dev/null || true
find "$STAGE" -name '*.pyc' -delete 2>/dev/null || true
find "$STAGE" -type d -exec chmod 0755 {} +
for d in "$STAGE/usr/local/bin" "$STAGE/usr/local/libexec" "$STAGE/usr/lib/systemd/system-sleep"; do
    [ -d "$d" ] && find "$d" -maxdepth 1 -type f -exec chmod 0755 {} +
done

if [ -d "$STAGE/etc" ]; then
    (cd "$STAGE" && find etc -type f | sort | sed 's|^|/|') > "$STAGE/DEBIAN/conffiles"
fi

cat <<EOF > "$STAGE/DEBIAN/control"
Package: ajaicore-power
Version: ${DEB_VER}
Section: admin
Priority: optional
Architecture: all
Maintainer: AjaiCore Project <archive@on-your-own.invalid>
Homepage: https://github.com/bajai7457-ux/on-my-own
Depends: python3, python3-gi, gir1.2-gtk-3.0, policykit-1 | pkexec
Description: AjaiCore Power Center (modes, validated PL1/PL2, dGPU shutdown, 2s top panel)
 Provides Efficiency/Balanced/Performance mode management via power-profiles-daemon,
 CPU EPP/turbo controls, validated intel-rapl & intel-rapl-mmio PL1/PL2 limits with
 factory backup & Reset to Default, optional dGPU shutdown (prime-select intel) in
 Efficiency mode when an iGPU is present, suspend/AC reapply hooks, and a non-waking
 Cinnamon top panel sensor applet updating every 2 seconds.
EOF

cat <<'EOF' > "$STAGE/DEBIAN/postinst"
#!/bin/sh
set -e
mkdir -p /var/lib/ajaicore-power /etc/ajaicore-power /run/ajaicore-power
exit 0
EOF
chmod 0755 "$STAGE/DEBIAN/postinst"

dpkg-deb --root-owner-group --build "$STAGE" "$OUT_DIR/ajaicore-power_${DEB_VER}_all.deb"
echo "I: Built $OUT_DIR/ajaicore-power_${DEB_VER}_all.deb"
