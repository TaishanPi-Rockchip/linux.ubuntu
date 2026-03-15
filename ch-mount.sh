#!/bin/bash

function mnt() {
    echo "MOUNTING"
    sudo mount -t proc /proc ${2}/proc
    sudo mount -t sysfs /sys ${2}/sys
    sudo mount -o bind /dev ${2}/dev
    sudo mount -o bind /dev/pts ${2}/dev/pts
}

function umnt() {
    echo "UNMOUNTING"
    for mnt_path in "${2}/dev/pts" "${2}/dev" "${2}/sys" "${2}/proc"; do
        if mountpoint -q "$mnt_path" 2>/dev/null; then
            sudo umount "$mnt_path" 2>/dev/null || sudo umount -l "$mnt_path" || echo "WARNING: Failed to umount $mnt_path"
        fi
    done
}

function check_mounts() {
    local rootfs_dir="${1}"
    local found=0
    for mnt_path in proc sys dev/pts dev; do
        if mountpoint -q "${rootfs_dir}/${mnt_path}" 2>/dev/null; then
            echo "WARNING: Stale mount detected: ${rootfs_dir}/${mnt_path}, cleaning up..."
            # Try normal unmount first, then lazy unmount if busy
            sudo umount "${rootfs_dir}/${mnt_path}" 2>/dev/null || \
            sudo umount -l "${rootfs_dir}/${mnt_path}" || {
                echo "ERROR: Failed to umount ${rootfs_dir}/${mnt_path}"
                exit 1
            }
            found=1
        fi
    done
    if [ "$found" -eq 1 ]; then
        echo "Stale mounts have been cleaned up."
    fi
}


if [ "$1" == "-m" ] && [ -n "$2" ] ;
then
    mnt $1 $2
elif [ "$1" == "-u" ] && [ -n "$2" ];
then
    umnt $1 $2
elif [ "$1" == "-c" ] && [ -n "$2" ];
then
    check_mounts $2
else
    echo ""
    echo "Either 1'st, 2'nd or both parameters were missing"
    echo ""
    echo "1'st parameter can be one of these: -m(mount) OR -u(umount) OR -c(check and clean)"
    echo "2'nd parameter is the full path of rootfs directory"
    echo ""
    echo "For example: ch-mount.sh -m /media/sdcard"
    echo ""
    echo 1st parameter : ${1}
    echo 2nd parameter : ${2}
fi
