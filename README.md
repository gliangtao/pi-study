# ros-study
Notebook of my study of Pi 4B embedded development

## Environment
HW: GMKtec EVO-X1 Pro AMD Ryzen™ AI 9 HX 470 AI Mini PC
OS: Ubuntu 26.04.1
Device HW: Raspberry Pi 4B v1.5

## Setup
```sh
setup/install_pi-gen.sh
```

## Local CI/CD before PR
TBD

## Daily study records
"study/" contains sub-folders, one "<DayId>-<Topic>" per day. Each day starts with "plan.md"; when user finishes the day's study, "notes.md" is created/updated with the user's study log, including questions, answers, practices, and other important topics.

## Cross-Compile the Kernel & snd-bcm2835 (Host PC)
Run these on a Debian/Ubuntu x86_64 host with an aarch64 cross-toolchain (64-bit kernel8.img is the standard target for Pi 4 B; note that starting with kernel 6.18, 32-bit kernel builds are no longer supported on BCM2711):

```bash
sudo apt update
sudo apt install -y git bc bison flex libssl-dev make libc6-dev libncurses-dev crossbuild-essential-arm64

git clone --depth=1 https://github.com/raspberrypi/linux.git
cd linux

make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- bcm2711_defconfig
grep -E "CONFIG_SND_BCM2835|CONFIG_SND_SOC_BCM2835" .config
# Expected output:
# CONFIG_SND_BCM2835_SOC_I2S=m
# CONFIG_SND_BCM2835=m

# Optional: interactive check/toggle. 
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- menuconfig
```

Build kernel image, loadable modules (including snd_bcm2835.ko), and Device Tree blobs/overlays:
```bash
make -j"$(nproc)" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- Image.gz modules dtbs
```

Stage the outputs into a clean directory so you can inspect them or drop them into an image:
```bash
mkdir -p /tmp/rpi4-out/boot /tmp/rpi4-out/root
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- INSTALL_MOD_PATH=/tmp/rpi4-out/root modules_install
cp arch/arm64/boot/Image.gz /tmp/rpi4-out/boot/kernel8.img
cp arch/arm64/boot/dts/broadcom/bcm2711-rpi-4-b.dtb /tmp/rpi4-out/boot/
cp arch/arm64/boot/dts/overlays/*.dtb* /tmp/rpi4-out/boot/overlays/ 2>/dev/null || true
```
Verification: Confirm snd-bcm2835.ko exists under /tmp/rpi4-out/root/lib/modules/ and kernel8.img is non-empty.


## Build the Base Raspberry Pi OS Image (pi-gen)
pi-gen bootstraps Debian and packages the official Raspberry Pi OS images. Building only Stage 2 (Lite) keeps compile/download time manageable:

```bash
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
```

Run the build (Docker avoids polluting your host if you're not on a matching Debian host):
```bash
sudo ./build-docker.sh
```

