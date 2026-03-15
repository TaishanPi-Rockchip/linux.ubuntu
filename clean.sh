#!/bin/bash

SCRIPT_DIR="$(dirname "$(realpath "$0")")"
cd "$SCRIPT_DIR" || exit 1

RED='\033[31m'
YELLOW='\033[33m'
CYAN='\033[36m'
GREEN='\033[32m'
NC='\033[0m'

msg()  { echo -e "${CYAN}$*${NC}"; }
warn() { echo -e "${YELLOW}$*${NC}"; }
err()  { echo -e "${RED}$*${NC}" >&2; }
ok()   { echo -e "${GREEN}$*${NC}"; }

CLEAN_ALL=0
CLEAN_ROOTFS=0
CLEAN_BASE=0
CLEAN_IMAGE=0
CLEAN_TEMP=0

show_help() {
    cat <<EOF
Ubuntu Build Cleanup Script

Usage: $0 [OPTIONS]

Options:
  -a, --all         Clean everything (rootfs, base, image, temp files)
  -r, --rootfs      Clean rootfs directory (binary/)
  -b, --base        Clean downloaded base tarball
  -i, --image       Clean generated rootfs image
  -t, --temp        Clean temporary files only (logs, wget-log, etc)
  -h, --help        Show this help message

Examples:
  $0 --all          # Clean everything
  $0 --rootfs       # Only clean binary/ directory
  $0 --temp         # Only clean temporary files
  $0 -r -t          # Clean rootfs and temp files

EOF
}

if [ $# -eq 0 ]; then
    show_help
    exit 0
fi

while [ $# -gt 0 ]; do
    case "$1" in
        -a|--all)
            CLEAN_ALL=1
            shift
            ;;
        -r|--rootfs)
            CLEAN_ROOTFS=1
            shift
            ;;
        -b|--base)
            CLEAN_BASE=1
            shift
            ;;
        -i|--image)
            CLEAN_IMAGE=1
            shift
            ;;
        -t|--temp)
            CLEAN_TEMP=1
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            err "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

if [ "$CLEAN_ALL" -eq 1 ]; then
    CLEAN_ROOTFS=1
    CLEAN_BASE=1
    CLEAN_IMAGE=1
    CLEAN_TEMP=1
fi

msg "=========================================="
msg "  Ubuntu Build Cleanup"
msg "=========================================="
msg ""

if [ "$CLEAN_ROOTFS" -eq 1 ]; then
    msg "Cleaning rootfs directory..."
    
    if [ -d "binary" ]; then
        warn "  Unmounting any stale mounts in binary/..."
        sudo ./ch-mount.sh -c binary 2>/dev/null || true
        
        warn "  Removing binary/ directory..."
        sudo rm -rf binary
        ok "  ✓ Rootfs directory cleaned"
    else
        ok "  ✓ No rootfs directory found"
    fi
    msg ""
fi

if [ "$CLEAN_BASE" -eq 1 ]; then
    msg "Cleaning base tarball..."
    
    FOUND=0
    
    if [ -L "ubuntu-base-arm64.tar.gz" ] || [ -f "ubuntu-base-arm64.tar.gz" ]; then
        warn "  Removing: ubuntu-base-arm64.tar.gz"
        rm -f ubuntu-base-arm64.tar.gz
        FOUND=1
    fi
    
    if [ -L "ubuntu-base-armhf.tar.gz" ] || [ -f "ubuntu-base-armhf.tar.gz" ]; then
        warn "  Removing: ubuntu-base-armhf.tar.gz"
        rm -f ubuntu-base-armhf.tar.gz
        FOUND=1
    fi
    
    for file in ubuntu-base-*.tar.gz; do
        if [ -f "$file" ] && [ ! -L "$file" ]; then
            warn "  Removing: $file"
            rm -f "$file"
            FOUND=1
        fi
    done
    
    if [ "$FOUND" -eq 1 ]; then
        ok "  ✓ Base tarball cleaned"
    else
        ok "  ✓ No base tarball found"
    fi
    msg ""
fi

if [ "$CLEAN_IMAGE" -eq 1 ]; then
    msg "Cleaning rootfs image..."
    
    if [ -f "ubuntu-rootfs.img" ]; then
        warn "  Removing: ubuntu-rootfs.img"
        sudo rm -f ubuntu-rootfs.img
        ok "  ✓ Rootfs image cleaned"
    else
        ok "  ✓ No rootfs image found"
    fi
    msg ""
fi

if [ "$CLEAN_TEMP" -eq 1 ]; then
    msg "Cleaning temporary files..."
    
    FOUND=0
    
    if [ -d "base-rootfs-temp" ]; then
        warn "  Removing: base-rootfs-temp/"
        sudo rm -rf base-rootfs-temp
        FOUND=1
    fi
    
    for file in wget-log wget-log.*; do
        if [ -f "$file" ]; then
            warn "  Removing: $file"
            sudo rm -f "$file"
            FOUND=1
        fi
    done
    
    for file in SHA256SUMS SHA256SUMS.*; do
        if [ -f "$file" ]; then
            warn "  Removing: $file"
            sudo rm -f "$file"
            FOUND=1
        fi
    done
    
    for file in *.log; do
        if [ -f "$file" ]; then
            warn "  Removing: $file"
            sudo rm -f "$file"
            FOUND=1
        fi
    done
    
    if [ "$FOUND" -eq 1 ]; then
        ok "  ✓ Temporary files cleaned"
    else
        ok "  ✓ No temporary files found"
    fi
    msg ""
fi

ok "=========================================="
ok "  Cleanup complete!"
ok "=========================================="
