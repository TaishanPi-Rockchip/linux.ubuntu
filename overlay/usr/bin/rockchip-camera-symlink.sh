#!/bin/bash
# Create video-cameraX symlinks for ISP mainpath nodes connected to real sensors via CIF.
# On RK3576 (and similar), multiple ISP virtual instances register *_mainpath nodes,
# but only those connected to rkcif-mipi-lvds have live sensors. This script assigns
# video-camera0, video-camera1, ... in order, skipping ISP instances with no sensor.
DEVICE="${1:-}"
[ -z "$DEVICE" ] && exit 0
VIDEODEV="/dev/$DEVICE"
[ -e "$VIDEODEV" ] || exit 0

for media in /dev/media*; do
    [ -e "$media" ] || continue
    topology=$(media-ctl -d "$media" -p 2>/dev/null) || continue
    # Check if this mainpath belongs to this media controller
    echo "$topology" | grep -q "$DEVICE" || continue
    # Only create symlink if this ISP has a CIF entity (live sensor connected)
    if echo "$topology" | grep -q "rkcif-mipi-lvds"; then
        # Find next available video-cameraX slot
        i=0
        while [ -e "/dev/video-camera${i}" ]; do
            # Already linked to this device, nothing to do
            [ "$(readlink -f /dev/video-camera${i} 2>/dev/null)" = "$VIDEODEV" ] && exit 0
            i=$((i + 1))
        done
        ln -sf "$VIDEODEV" "/dev/video-camera${i}"
        logger -t rockchip-camera "video-camera${i} -> $VIDEODEV via $media"
    fi
    break
done
