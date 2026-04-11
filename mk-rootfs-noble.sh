#!/bin/bash -e

# Directory contains the target rootfs
TARGET_ROOTFS_DIR="binary"

case "${ARCH:-$1}" in
	arm|arm32|armhf)
		ARCH=armhf
		;;
	*)
		ARCH=arm64
		;;
esac

echo -e "\033[36m Building for $ARCH \033[0m"

if [ ! $VERSION ]; then
	VERSION="release"
fi

echo -e "\033[36m Building for $VERSION \033[0m"

if [ ! -e ubuntu-base-arm64.tar.gz ]; then
	echo "\033[36m Run mk-base-ubuntu.sh first \033[0m"
	exit -1
fi

echo -e "\033[36m Extract Ubuntu Base image \033[0m"
sudo mkdir -p $TARGET_ROOTFS_DIR
sudo tar -xpf ubuntu-base-arm64.tar.gz -C $TARGET_ROOTFS_DIR

# packages folder
sudo mkdir -p $TARGET_ROOTFS_DIR/packages
sudo cp -rpf packages/$ARCH/* $TARGET_ROOTFS_DIR/packages

# overlay folder (use rsync to properly handle symlink overwriting)
sudo rsync -a --checksum --no-owner --no-group overlay/ $TARGET_ROOTFS_DIR/

# desktop-specific overlay
DESKTOP_TARGET="${RK_UBUNTU_TARGET:-gnome}"
if [ -d "overlay-${DESKTOP_TARGET}" ]; then
	sudo rsync -a --checksum --no-owner --no-group overlay-${DESKTOP_TARGET}/ $TARGET_ROOTFS_DIR/
fi

# overlay-firmware folder
# sudo rsync -a --checksum --no-owner --no-group overlay-firmware/ $TARGET_ROOTFS_DIR/

# overlay-debug folder
# adb, video, camera test file
# if [ "$VERSION" == "debug" ]; then
# 	sudo cp -rpf overlay-debug/* $TARGET_ROOTFS_DIR/ 2>/dev/null || true
# fi

# config folder (for hooks and package lists)
sudo mkdir -p $TARGET_ROOTFS_DIR/config
sudo cp -rpf config/* $TARGET_ROOTFS_DIR/config/

# camera firmware
sudo mkdir -p "$TARGET_ROOTFS_DIR/etc/iqfiles"
sudo mkdir -p "$TARGET_ROOTFS_DIR/data"
sudo cp -rpf ../external/camera_engine_rkaiq/rkaiq/iqfiles/isp32/* "$TARGET_ROOTFS_DIR/etc/iqfiles/" 2>/dev/null || true
sudo cp -rpf ../external/camera_engine_rkaiq/rkaiq/iqfiles/LDCH_mesh_* "$TARGET_ROOTFS_DIR/etc/iqfiles/" 2>/dev/null || true
sudo cp -rpf ../external/camera_engine_rkaiq/rkaiq/iqfiles/*.ini "$TARGET_ROOTFS_DIR/etc/iqfiles/" 2>/dev/null || true
sudo cp -rpf ../external/camera_engine_rkaiq/rkaiq/iqfiles/*.xml "$TARGET_ROOTFS_DIR/etc/iqfiles/" 2>/dev/null || true

# bluetooth firmware symlinks for AP6256 (fix for rk_wifibt_init)
echo -e "\033[36m Creating bluetooth firmware symlinks \033[0m"
sudo mkdir -p "$TARGET_ROOTFS_DIR/system/etc/firmware"
sudo mkdir -p "$TARGET_ROOTFS_DIR/lib/firmware/brcm"
sudo mkdir -p "$TARGET_ROOTFS_DIR/vendor/etc"

# Build tspi-overlay-config tool
if [ -d "tspi-overlay-config" ]; then
	echo -e "\033[36m Building tspi-overlay-config... \033[0m"
	(cd tspi-overlay-config && ./scripts/build.sh) || {
		echo -e "\033[33m Warning: tspi-overlay-config build failed, skipping \033[0m"
	}
fi

echo -e "\033[36m Change root.....................\033[0m"

./ch-mount.sh -u $TARGET_ROOTFS_DIR || true

ID=$(stat --format %u $TARGET_ROOTFS_DIR)

# Create mount point directories if they don't exist
sudo mkdir -p $TARGET_ROOTFS_DIR/proc
sudo mkdir -p $TARGET_ROOTFS_DIR/sys
sudo mkdir -p $TARGET_ROOTFS_DIR/dev
sudo mkdir -p $TARGET_ROOTFS_DIR/dev/pts

./ch-mount.sh -m $TARGET_ROOTFS_DIR

# Ensure mounts are cleaned up on exit (including abnormal termination)
trap './ch-mount.sh -u '"$TARGET_ROOTFS_DIR"' 2>/dev/null || true' EXIT

# Copy chroot script into the rootfs
sudo cp chroot-script.sh $TARGET_ROOTFS_DIR/tmp/

# Register QEMU static binary into chroot (required for ARM64 binary execution via binfmt_misc)
QEMU_ARCH="aarch64"
QEMU_INTERPRETER=$(grep -m1 "^interpreter" /proc/sys/fs/binfmt_misc/qemu-${QEMU_ARCH} 2>/dev/null | awk '{print $2}')
if [ -z "$QEMU_INTERPRETER" ]; then
	echo -e "\033[31m ERROR: binfmt_misc/qemu-${QEMU_ARCH} not found. Is qemu-user-static installed? \033[0m"
	exit 1
fi
QEMU_DEST="$TARGET_ROOTFS_DIR$(dirname $QEMU_INTERPRETER)"
sudo mkdir -p "$QEMU_DEST"
sudo cp "$QEMU_INTERPRETER" "$QEMU_DEST/"
echo -e "\033[36m Registered QEMU: $QEMU_INTERPRETER \033[0m"

# Prepare mirror configuration
if [ -n "$RK_UBUNTU_MIRROR" ]; then
	echo "$RK_UBUNTU_MIRROR" | sudo tee $TARGET_ROOTFS_DIR/tmp/ubuntu_mirror.conf > /dev/null
else
	echo "" | sudo tee $TARGET_ROOTFS_DIR/tmp/ubuntu_mirror.conf > /dev/null
fi

# Execute chroot script with environment variables
sudo chroot $TARGET_ROOTFS_DIR /bin/bash -c "export RK_UBUNTU_TARGET='${RK_UBUNTU_TARGET:-gnome}' && /bin/bash /tmp/chroot-script.sh $ID $VERSION" 2>&1 | stdbuf -oL tr -d '\r'

# Cleanup
sudo rm -f $TARGET_ROOTFS_DIR/tmp/chroot-script.sh
sudo rm -f "$TARGET_ROOTFS_DIR$QEMU_INTERPRETER"

./ch-mount.sh -u $TARGET_ROOTFS_DIR || true

echo -e "\033[32m Root filesystem preparation completed successfully \033[0m"
