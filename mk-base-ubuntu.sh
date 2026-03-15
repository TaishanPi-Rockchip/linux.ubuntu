#!/bin/bash

ARCH=${ARCH:-arm64}
RELEASE=${RELEASE:-noble}
UBUNTU_BASE_VERSION="24.04.4"
SCRIPT_DIR="$(dirname "$(realpath "$0")")"

RED='\033[31m'
YELLOW='\033[33m'
CYAN='\033[36m'
GREEN='\033[32m'
NC='\033[0m'

msg()  { echo -e "${CYAN}$*${NC}"; }
warn() { echo -e "${YELLOW}$*${NC}"; }
err()  { echo -e "${RED}$*${NC}" >&2; }
ok()   { echo -e "${GREEN}$*${NC}"; }

if [ "$(realpath "$PWD")" != "$SCRIPT_DIR" ]; then
    err "Must be run from $(basename $SCRIPT_DIR)/ directory"
    err "Run: cd $SCRIPT_DIR && ./$(basename $0)"
    exit 1
fi

case "$ARCH" in
    arm64|armhf) ;;
    *)
        err "Unsupported ARCH: $ARCH (supported: arm64, armhf)"
        exit 1
        ;;
esac

msg "=========================================="
msg "  Ubuntu Base Downloader"
msg "=========================================="
msg "Architecture: $ARCH"
msg "Release: $RELEASE ($UBUNTU_BASE_VERSION)"
msg ""

for tool in curl wget tar awk sha256sum; do
    if ! command -v "$tool" &>/dev/null; then
        err "Required tool not found: $tool"
        err ""
        err "Install with:"
        err "  sudo apt-get install curl wget coreutils"
        exit 1
    fi
done

ok "All required tools found"

UBUNTU_BASE_FILE="ubuntu-base-${UBUNTU_BASE_VERSION}-base-${ARCH}.tar.gz"
FINAL_SYMLINK="ubuntu-base-${ARCH}.tar.gz"

if [ -f "$UBUNTU_BASE_FILE" ] && tar -tzf "$UBUNTU_BASE_FILE" &>/dev/null; then
    msg "Ubuntu Base already exists and is valid: ${UBUNTU_BASE_FILE}"
    ln -sf "${UBUNTU_BASE_FILE}" "${FINAL_SYMLINK}"
    ok "Ubuntu Base preparation complete!"
    exit 0
fi

test_download_source() {
    local url="$1"
    local test_file="${UBUNTU_BASE_FILE}"
    local full_url="${url}/${test_file}"
    
    local start_time=$(date +%s%3N)
    if curl -s -I -m 5 --connect-timeout 3 "$full_url" 2>/dev/null | grep -q "200 OK\|302 Found"; then
        local end_time=$(date +%s%3N)
        local elapsed=$((end_time - start_time))
        echo "$elapsed"
        return 0
    else
        echo "9999"
        return 1
    fi
}

select_fastest_download_source() {
    local sources=()
    
    sources=(
        "http://cdimage.ubuntu.com/ubuntu-base/releases/${UBUNTU_BASE_VERSION}/release"
        "http://mirrors.ustc.edu.cn/ubuntu-cdimage/ubuntu-base/releases/${UBUNTU_BASE_VERSION}/release"
        "http://mirrors.tuna.tsinghua.edu.cn/ubuntu-cdimage/ubuntu-base/releases/${UBUNTU_BASE_VERSION}/release"
        "http://mirrors.aliyun.com/ubuntu-cdimage/ubuntu-base/releases/${UBUNTU_BASE_VERSION}/release"
    )
    
    msg "Testing download sources..." >&2
    
    local fastest_source=""
    local fastest_time=9999
    
    for source in "${sources[@]}"; do
        msg "  Testing: $source" >&2
        local speed=$(test_download_source "$source")
        
        if [ "$speed" -lt "$fastest_time" ]; then
            fastest_time=$speed
            fastest_source=$source
        fi
        
        if [ "$speed" -eq 9999 ]; then
            warn "    Failed or timeout" >&2
        else
            ok "    Response time: ${speed}ms" >&2
        fi
    done
    
    if [ -n "$fastest_source" ] && [ "$fastest_time" -ne 9999 ]; then
        ok "Selected fastest source: $fastest_source (${fastest_time}ms)" >&2
        echo "$fastest_source"
        return 0
    else
        err "All sources failed, using default" >&2
        echo "${sources[0]}"
        return 1
    fi
}

verify_sha256() {
    local file="$1"
    local url="$2"
    local sha256file="SHA256SUMS"
    
    msg "Verifying SHA256 checksum..."
    rm -f "$sha256file"
    
    if ! curl -s -f --max-time 10 -o "$sha256file" "${url}/${sha256file}" 2>/dev/null; then
        warn "Could not fetch SHA256SUMS, skipping verification"
        rm -f "$sha256file"
        return 0
    fi
    
    local expected
    expected=$(grep "${file}" "$sha256file" | awk '{print $1}')
    rm -f "$sha256file"
    
    if [ -z "$expected" ]; then
        warn "No checksum found for ${file}, skipping verification"
        return 0
    fi
    
    local actual
    actual=$(sha256sum "$file" | awk '{print $1}')
    
    if [ "$expected" = "$actual" ]; then
        ok "SHA256 checksum verified OK"
        return 0
    else
        err "SHA256 mismatch!"
        err "  Expected: $expected"
        err "  Actual:   $actual"
        return 1
    fi
}

download_and_verify() {
    local url="$1"
    local file="$2"
    
    msg "Downloading: ${url}/${file}"
    
    rm -f "${file}"
    
    if ! curl -L --progress-bar -o "${file}" "${url}/${file}"; then
        err "Download failed"
        rm -f "${file}"
        return 1
    fi
    
    if ! tar -tzf "${file}" &>/dev/null; then
        err "Downloaded file is not a valid tar.gz archive"
        rm -f "${file}"
        return 1
    fi
    
    if ! verify_sha256 "${file}" "${url}"; then
        rm -f "${file}"
        return 1
    fi
    
    return 0
}

cleanup() {
    if [ -n "$DOWNLOAD_IN_PROGRESS" ]; then
        warn "Download interrupted, removing partial file..."
        rm -f "${UBUNTU_BASE_FILE}"
    fi
}
trap cleanup INT TERM

if [ -n "$RK_UBUNTU_DOWNLOAD_URL" ]; then
    msg "Using manually specified download URL: $RK_UBUNTU_DOWNLOAD_URL"
    DOWNLOAD_URL="$RK_UBUNTU_DOWNLOAD_URL"
else
    msg "Auto-selecting fastest download source..."
    msg ""
    DOWNLOAD_URL=$(select_fastest_download_source)
fi

msg ""
msg "Starting download..."
msg "Source: $DOWNLOAD_URL"
msg ""
DOWNLOAD_IN_PROGRESS=1

if ! download_and_verify "$DOWNLOAD_URL" "$UBUNTU_BASE_FILE"; then
    DOWNLOAD_IN_PROGRESS=
    
    warn "Primary source failed, trying fallback sources..."
    
    FALLBACK_SOURCES=(
        "http://cdimage.ubuntu.com/ubuntu-base/releases/${UBUNTU_BASE_VERSION}/release"
        "http://mirrors.ustc.edu.cn/ubuntu-cdimage/ubuntu-base/releases/${UBUNTU_BASE_VERSION}/release"
    )
    
    SUCCESS=0
    for fallback in "${FALLBACK_SOURCES[@]}"; do
        if [ "$fallback" = "$DOWNLOAD_URL" ]; then
            continue
        fi
        
        msg "Trying: $fallback"
        DOWNLOAD_IN_PROGRESS=1
        if download_and_verify "$fallback" "$UBUNTU_BASE_FILE"; then
            SUCCESS=1
            break
        fi
        DOWNLOAD_IN_PROGRESS=
    done
    
    if [ "$SUCCESS" -eq 0 ]; then
        err "Failed to download Ubuntu Base from all sources!"
        exit 1
    fi
fi

DOWNLOAD_IN_PROGRESS=

FILE_SIZE=$(du -h "$UBUNTU_BASE_FILE" | cut -f1)
ok "Download complete: $UBUNTU_BASE_FILE ($FILE_SIZE)"

ln -sf "${UBUNTU_BASE_FILE}" "${FINAL_SYMLINK}"

ok "=========================================="
ok "  Ubuntu Base preparation complete!"
ok "=========================================="
ok "Output: $UBUNTU_BASE_FILE"
ok "Symlink: $FINAL_SYMLINK"
ok ""
