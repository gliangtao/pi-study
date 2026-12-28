#!/usr/bin/env bash
set -euo pipefail

REPO="https://github.com/RPi-Distro/pi-gen.git"
DIR="pi-gen"

# Clone only if we are not already inside a pi-gen checkout
if [ ! -d ".git" ] || [[ "$(git remote get-url origin 2>/dev/null)" != *RPi-Distro/pi-gen* ]]; then
    if [ ! -d "$DIR" ]; then
        git clone --depth=1 "$REPO" "$DIR"
    fi
    cd "$DIR"
fi

cat <<'EOF' > config
IMG_NAME="rpi4-audio-lab"
RELEASE="trixie"
ENABLE_SSH=1
STAGE_LIST="stage0 stage1 stage2"
EOF

# Do NOT touch stage0/SKIP or stage1/SKIP on a fresh build (stage2 needs their rootfs).
# Keep stage0/stage1 from exporting redundant images, and ensure stage2 exports Lite.
touch ./stage0/SKIP_IMAGES ./stage1/SKIP_IMAGES
rm -f ./stage0/SKIP ./stage1/SKIP ./stage2/SKIP_IMAGES

# Skip desktop stages if they exist in the tree
for s in stage3 stage4 stage5; do
    [ -d "./$s" ] && touch "./$s/SKIP"
done

# Optional: ensure ALSA CLI tools (aplay, amixer) are included for audio bring-up
if [ -f "./stage2/01-sys-tweaks/00-packages" ] && ! grep -qx "alsa-utils" "./stage2/01-sys-tweaks/00-packages"; then
    echo "alsa-utils" >> "./stage2/01-sys-tweaks/00-packages"
fi
