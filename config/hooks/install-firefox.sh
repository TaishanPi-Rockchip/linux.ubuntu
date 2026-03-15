#!/bin/bash
set -e

echo "Installing Mozilla Firefox from PPA..."

apt-get remove -y firefox 2>/dev/null || true

add-apt-repository -y ppa:mozillateam/ppa

cat > /etc/apt/preferences.d/mozilla-firefox << 'EOF'
Package: *
Pin: release o=LP-PPA-mozillateam
Pin-Priority: 1001

Package: firefox
Pin: version 1:1snap*
Pin-Priority: -1
EOF

apt-get update
apt-get install -y firefox

echo "Mozilla Firefox installed successfully"
