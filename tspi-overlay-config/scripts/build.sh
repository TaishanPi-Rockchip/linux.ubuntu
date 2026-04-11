#!/bin/bash
# build.sh — TaishanPi-3 DTBO config tool build script
# Auto-detect/install Go, cross-compile arm64 binary
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BINARY="tspi-overlay-config"
INSTALL_DIR="${PROJECT_DIR}/../binary/usr/local/bin"
GO_VERSION="1.23.8"

cd "$PROJECT_DIR"

# detect Go
find_go() {
    if command -v go &>/dev/null; then
        echo "$(command -v go)"
        return 0
    fi
    if [ -x "/usr/local/go/bin/go" ]; then
        echo "/usr/local/go/bin/go"
        return 0
    fi
    return 1
}

install_go() {
    local arch
    arch=$(uname -m)
    case "$arch" in
        x86_64)  arch="amd64" ;;
        aarch64) arch="arm64" ;;
        *)       echo "Unsupported architecture: $arch"; exit 1 ;;
    esac

    local tarball="go${GO_VERSION}.linux-${arch}.tar.gz"
    local url="https://go.dev/dl/${tarball}"
    local tmpdir="/tmp/go-install-$$"

    echo "Downloading Go ${GO_VERSION}..."
    mkdir -p "$tmpdir"
    curl -sL "$url" -o "${tmpdir}/${tarball}"

    echo "Installing to /usr/local/go..."
    sudo rm -rf /usr/local/go
    sudo tar -C /usr/local -xzf "${tmpdir}/${tarball}"
    rm -rf "$tmpdir"

    echo "/usr/local/go/bin/go"
}

GO_BIN=""
if GO_BIN=$(find_go); then
    echo "Found Go: $GO_BIN ($($GO_BIN version))"
else
    echo "Go not found, installing..."
    GO_BIN=$(install_go)
    echo "Go installed: $GO_BIN ($($GO_BIN version))"
fi

export PATH="$(dirname "$GO_BIN"):$PATH"

# download dependencies
echo "Downloading dependencies..."
export GOPROXY="${GOPROXY:-https://goproxy.cn,direct}"
go mod tidy

# cross-compile
echo "Building arm64 binary..."
CGO_ENABLED=0 GOOS=linux GOARCH=arm64 go build -ldflags="-s -w" -o "$BINARY" .

# verify
file "$BINARY"
ls -lh "$BINARY"

# install to binary directory
sudo mkdir -p "$INSTALL_DIR"
sudo install -m 755 "$BINARY" "$INSTALL_DIR/$BINARY"
echo "Installed to: $INSTALL_DIR/$BINARY"
echo "Build complete!"
