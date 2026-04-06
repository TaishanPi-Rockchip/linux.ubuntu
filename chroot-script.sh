#!/bin/bash
set -e

# ── Strict error handling ──────────────────────────────────────────────
# trap ERR: print the exact line that failed, making silent failures impossible
# NOTE: do NOT use set -E here — it propagates ERR into functions and breaks
# intentional failure-testing patterns like "if ${APT_INSTALL} ...; then"

_chroot_err_handler() {
	local exit_code=$?
	local line_no=$1
	local cmd=$2
	echo ""
	echo -e "\033[31m ╔══════════════════════════════════════════════════════════════╗ \033[0m"
	echo -e "\033[31m ║  FATAL: chroot-script.sh FAILED                            ║ \033[0m"
	echo -e "\033[31m ║  Line:     $line_no \033[0m"
	echo -e "\033[31m ║  Command:  $cmd \033[0m"
	echo -e "\033[31m ║  Exit:     $exit_code \033[0m"
	echo -e "\033[31m ╚══════════════════════════════════════════════════════════════╝ \033[0m"
	echo ""
	echo -e "\033[31m The rootfs is INCOMPLETE. Do NOT flash this image. \033[0m"
	echo -e "\033[31m Fix the error above and rebuild. \033[0m"
	exit $exit_code
}
trap '_chroot_err_handler ${LINENO} "${BASH_COMMAND}"' ERR

# Helper: assert a critical condition or abort with a clear message
assert_ok() {
	local msg="$1"
	shift
	if ! "$@"; then
		echo -e "\033[31m ASSERT FAILED: $msg \033[0m"
		echo -e "\033[31m Command: $* \033[0m"
		exit 1
	fi
}

BUILD_ID="$1"
BUILD_VERSION="$2"
UBUNTU_TARGET="${RK_UBUNTU_TARGET:-gnome}"

echo -e "\033[36m Building Ubuntu with desktop: $UBUNTU_TARGET \033[0m"

if [ "$BUILD_ID" -ne 0 ] 2>/dev/null; then
	find / -user "$BUILD_ID" -exec chown -h 0:0 {} \; 2>/dev/null || true
fi

# Fix ownership of existing home directories (only if user exists)
if [ -d /home ]; then
	for u in $(ls /home/ 2>/dev/null); do
		if id "$u" >/dev/null 2>&1; then
			chown -h -R $u:$u /home/$u 2>/dev/null || true
		fi
	done
fi

echo "nameserver 114.114.114.114" > /etc/resolv.conf
echo "nameserver 223.5.5.5" >> /etc/resolv.conf
echo "nameserver 8.8.8.8" >> /etc/resolv.conf

mkdir -p /etc/systemd/resolved.conf.d
cat > /etc/systemd/resolved.conf.d/dns.conf << 'EOF'
[Resolve]
DNS=114.114.114.114 223.5.5.5
FallbackDNS=8.8.8.8 8.8.4.4
EOF

rm -f /var/lib/dpkg/statoverride
export DEBIAN_FRONTEND=noninteractive
export DEBIAN_PRIORITY=critical
export DEBCONF_NONINTERACTIVE_SEEN=true
export PYTHONDONTWRITEBYTECODE=1
export PIP_NO_CACHE_DIR=1
export TERM=dumb
export NO_COLOR=1
export DPKG_PROGRESS_FD=0

cat > /etc/apt/apt.conf.d/99-no-conffile-prompt << 'DPKG'
Dpkg::Options {
   "--force-confdef";
   "--force-confold";
}
DPKG

cat > /etc/apt/apt.conf.d/99-build-no-progress << 'NOPROGRESS'
Dpkg::Progress "0";
Dpkg::Progress-Fancy "0";
Dpkg::Use-Pty "0";
APT::Color "0";
Acquire::Progress "0";
Acquire::Progress::Fancy "0";
NOPROGRESS

echo -e "\033[36m Disable apport during build to avoid qemu errors \033[0m"
systemctl stop apport.service 2>/dev/null || true
systemctl disable apport.service 2>/dev/null || true
mkdir -p /etc/default
echo "enabled=0" > /etc/default/apport

echo -e "\033[36m Ensure apt cache directories exist \033[0m"
mkdir -p /var/cache/apt/archives/partial
mkdir -p /var/lib/apt/lists/partial

if [ -f /tmp/ubuntu_mirror.conf ]; then
	UBUNTU_MIRROR=$(cat /tmp/ubuntu_mirror.conf)
	rm -f /tmp/ubuntu_mirror.conf
	
	if [ -n "$UBUNTU_MIRROR" ]; then
		echo -e "\033[36m Configuring APT sources with mirror: $UBUNTU_MIRROR \033[0m"
		
		case "$UBUNTU_MIRROR" in
			http://*|https://*)
				MIRROR_URL="$UBUNTU_MIRROR"
				;;
			*)
				MIRROR_URL="http://${UBUNTU_MIRROR}"
				;;
		esac
		
		if ! echo "$MIRROR_URL" | grep -q "/ubuntu-ports\|/ubuntu"; then
			ARCH=$(dpkg --print-architecture)
			if [ "$ARCH" = "arm64" ] || [ "$ARCH" = "armhf" ]; then
				if echo "$MIRROR_URL" | grep -q "archive.ubuntu.com"; then
					MIRROR_URL=$(echo "$MIRROR_URL" | sed 's|archive.ubuntu.com|ports.ubuntu.com|')
				fi
				MIRROR_URL="${MIRROR_URL}/ubuntu-ports"
			else
				MIRROR_URL="${MIRROR_URL}/ubuntu"
			fi
		fi
		
	RELEASE=$(lsb_release -cs 2>/dev/null || echo "noble")
	
	mkdir -p /etc/apt/sources.list.d
	
	cat > /etc/apt/sources.list.d/ubuntu.sources <<EOF
Types: deb
URIs: $MIRROR_URL
Suites: $RELEASE $RELEASE-updates $RELEASE-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
EOF
	
	if [ -f /etc/apt/sources.list ]; then
		mv /etc/apt/sources.list /etc/apt/sources.list.bak
	fi
	
	cat > /etc/apt/sources.list <<EOF
# Legacy format (backup only, .sources file is used)
# deb $MIRROR_URL $RELEASE main restricted universe multiverse
# deb $MIRROR_URL $RELEASE-updates main restricted universe multiverse
# deb $MIRROR_URL $RELEASE-security main restricted universe multiverse
EOF
	
	echo -e "\033[32m APT sources configured: \033[0m"
	echo -e "\033[32m   - Format: DEB822 (.sources) \033[0m"
	echo -e "\033[32m   - Mirror: $MIRROR_URL \033[0m"
	else
		echo -e "\033[33m No mirror specified, using default sources.list \033[0m"
	fi
else
	echo -e "\033[33m No mirror configuration found, using default sources.list \033[0m"
fi

export APT_INSTALL="apt-get -o Dpkg::Use-Pty=0 install -fyq --allow-downgrades"

apt-get -o Dpkg::Use-Pty=0 update

echo -e "\033[36m Installing essential system packages from config \033[0m"
if [ -f "/config/package-lists/essential.list" ]; then
	ESSENTIAL_PACKAGES=$(sed 's/#.*//;/^[[:space:]]*$/d' /config/package-lists/essential.list | tr '\n' ' ')
	if [ -n "$ESSENTIAL_PACKAGES" ]; then
		echo "Essential packages: $ESSENTIAL_PACKAGES"
		${APT_INSTALL} $ESSENTIAL_PACKAGES < /dev/null
	fi
else
	echo -e "\033[33m Warning: essential.list not found, installing minimal packages \033[0m"
	${APT_INSTALL} python3 python3-minimal \
		ca-certificates apt-transport-https \
		systemd systemd-sysv dbus \
		adduser passwd sudo \
		lsb-release libcap2-bin \
		< /dev/null
fi

echo -e "\033[36m Verifying python3 installation \033[0m"
python3 --version || {
    echo -e "\033[31m ERROR: Python3 installation failed! \033[0m"
    exit 1
}

echo -e "\033[36m Diverting ALSA UCM2 configuration \033[0m"
dpkg-divert --local --add /usr/share/alsa/ucm2/ucm.conf

echo -e "\033[36m Stage 1: Upgrading base system \033[0m"
apt-get -o Dpkg::Use-Pty=0 upgrade -yq

echo -e "\033[36m Stage 2: Fixing broken dependencies \033[0m"
dpkg --configure -a || true
apt-get -o Dpkg::Use-Pty=0 install -fyq

install_packages_from_list() {
	local list_file="$1"
	local list_name=$(basename "$list_file" .list)

	if [ ! -f "$list_file" ]; then
		echo "Warning: Package list not found: $list_file"
		return 1
	fi

	echo -e "\033[36m Installing packages from $list_name.list \033[0m"

	local packages
	packages=$(sed 's/#.*//;/^[[:space:]]*$/d' "$list_file")

	if [ -z "$packages" ]; then
		echo "No packages found in $list_name"
		return 1
	fi

	local total
	total=$(echo "$packages" | wc -l)
	echo "Total packages to install: $total"

	# Phase 1: bulk install — one apt call for all packages, much faster
	local pkg_list
	pkg_list=$(echo "$packages" | tr '\n' ' ')
	echo -e "\033[36m Phase 1: bulk installing all $total packages... \033[0m"
	if ${APT_INSTALL} $pkg_list; then
		echo -e "\033[32m All $total packages installed successfully \033[0m"
		return 0
	fi

	# Phase 2: bulk failed, retry one by one to identify bad packages
	echo -e "\033[33m Bulk install failed, retrying packages individually... \033[0m"
	
	local failed_packages=""
	local success_count=0
	local fail_count=0

	while IFS= read -r pkg; do
		[ -z "$pkg" ] && continue
		echo -e "\033[36m Installing $pkg... \033[0m"
		if ${APT_INSTALL} "$pkg"; then
			echo -e "\033[32m ✓ $pkg installed successfully \033[0m"
			((success_count++))
		else
			echo -e "\033[31m ✗ $pkg installation failed \033[0m"
			failed_packages="$failed_packages $pkg"
			((fail_count++))
		fi
	done <<< "$packages"

	echo -e "\033[36m Summary for $list_name: $success_count succeeded, $fail_count failed \033[0m"

	if [ -n "$failed_packages" ]; then
		echo -e "\033[33m Failed packages:$failed_packages \033[0m"
	fi

	[ $success_count -gt 0 ] && return 0 || return 1
}

install_packages_from_lists_dir() {
	local lists_dir="$1"
	
	if [ ! -d "$lists_dir" ]; then
		echo "Warning: Package lists directory not found: $lists_dir"
		return 1
	fi
	
	echo -e "\033[36m Reading package lists from: $lists_dir \033[0m"
	
	for list_file in "$lists_dir"/*.list; do
		if [ -f "$list_file" ]; then
			local list_name=$(basename "$list_file")
			if [ "$list_name" = "essential.list" ]; then
				echo "Skipping $list_name (already installed)"
				continue
			fi
			install_packages_from_list "$list_file" || true
		fi
	done
}

echo -e "\033[36m Pre-fix dictionaries-common issue \033[0m"
rm -f /usr/share/dict/words.pre-dictionaries-common 2>/dev/null || true

echo -e "\033[36m Fix any broken packages from upgrade \033[0m"
for i in 1 2 3; do
    echo "Attempt $i to configure packages..."
    dpkg --configure -a 2>&1 | tee /tmp/dpkg-configure-$i.log || true
    apt-get -o Dpkg::Use-Pty=0 install -fyq 2>&1 | tee /tmp/apt-fix-$i.log || true
    if ! dpkg -l | grep -q "^iU\|^iF"; then
        echo "All packages configured successfully"
        break
    fi
    sleep 2
done

if [ -d "/config/package-lists" ]; then
	echo -e "\033[36m Installing packages from config/package-lists \033[0m"
	install_packages_from_list "/config/package-lists/${UBUNTU_TARGET}-base.list" || true
	install_packages_from_list "/config/package-lists/hardware.list" || true
fi

echo -e "\033[36m Install Rockchip hardware packages \033[0m"

echo -e "\033[36m Install libmali dependencies first \033[0m"
${APT_INSTALL} libxcb-dri2-0 libxcb-dri3-0 libxcb-present0 libxcb-sync1 libxcb-xfixes0 libwayland-server0

# install desktop-specific packages
if [ "$UBUNTU_TARGET" = "gnome" ]; then
    echo -e "\033[36m GNOME: Skipping local wayland packages (using system versions) \033[0m"
    echo -e "\033[36m GNOME already includes Wayland support from Ubuntu repositories \033[0m"
elif [ "$UBUNTU_TARGET" = "xubuntu" ]; then
    echo -e "\033[36m Xubuntu: Downgrade gstreamer BEFORE installing Rockchip hardware packages \033[0m"

    echo -e "\033[36m Install RGA first (librga2 is a hard dependency of gstreamer 1.22.9) \033[0m"
    dpkg -i /packages/rga/*.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq
    dpkg -i /packages/rga2/*.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq

    echo -e "\033[36m Install libjpeg62-turbo from local deb (Debian Bookworm, not in Ubuntu repos) \033[0m"
    dpkg -i /packages/libjpeg/*.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq
    assert_ok "libjpeg62-turbo must be installed" dpkg -l libjpeg62-turbo

    echo -e "\033[36m Remove packages that depend on newer gstreamer \033[0m"
    apt-get -o Dpkg::Use-Pty=0 remove -yq \
        gstreamer1.0-opencv gstreamer1.0-wpe \
        libgstreamer-opencv1.0-0 \
        cheese libcheese-gtk25 libcheese8 \
        libgtk-4-media-gstreamer \
        libwebkit2gtk-4.1-0 libwebkitgtk-6.0-4 \
        || true

    echo -e "\033[36m Install gst-plugins packages (1.22.9) \033[0m"
    dpkg -i --force-downgrade /packages/gst-plugins-base1.0/*.deb || {
        echo -e "\033[31m Failed to install gst-plugins-base \033[0m"
        apt-get -o Dpkg::Use-Pty=0 install -fyq
    }

    dpkg -i --force-downgrade /packages/gst-plugins-ugly1.0/*.deb || {
        echo -e "\033[31m Failed to install gst-plugins-ugly \033[0m"
        apt-get -o Dpkg::Use-Pty=0 install -fyq
    }

    apt-mark hold gstreamer1.0-rockchip1 gstreamer1.0-plugins-bad \
        gstreamer1.0-plugins-base gstreamer1.0-plugins-base-apps \
        gstreamer1.0-plugins-good gstreamer1.0-plugins-ugly \
        gstreamer1.0-alsa gstreamer1.0-gl gstreamer1.0-x \
        libgstreamer-gl1.0-0 libgstreamer-plugins-base1.0-0 \
        gir1.2-gst-plugins-base-1.0 || true

    echo -e "\033[32m Gstreamer downgraded to 1.22.9 for Xubuntu \033[0m"
fi

echo -e "\033[36m Install RGA - 2D Graphics \033[0m"
dpkg -i /packages/rga/*.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq
dpkg -i /packages/rga2/*.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq

echo -e "\033[36m Install libdrm \033[0m"
dpkg -i /packages/libdrm/*.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq

echo -e "\033[36m Install libdrm-cursor \033[0m"
dpkg -i /packages/libdrm-cursor/*.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq

echo -e "\033[36m Install Video - MPP + GStreamer \033[0m"
dpkg -i /packages/mpp/*.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq

echo -e "\033[36m Check gstreamer version before installing gst-rkmpp \033[0m"
GST_VERSION=$(dpkg -l | grep "gstreamer1.0-plugins-base" | awk '{print $3}' | head -1)
echo "Current gstreamer version: $GST_VERSION"

dpkg -i /packages/gst-rkmpp/*.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq

echo -e "\033[36m Install Mali GPU driver - Bifrost G52 \033[0m"
dpkg -i /packages/libmali/libmali-bifrost-g52-g24p0-x11-wayland-gbm_1.9-1_arm64.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq

echo -e "\033[36m Install Camera \033[0m"
dpkg -i /packages/libv4l/libv4l-rkmpp*.deb 2>/dev/null || true

echo -e "\033[36m Copy packages \033[0m"
cp /packages/libmali/libmali-*-x11*.deb / || true
cp -rf /packages/rkisp/*.deb / || true
cp -rf /packages/rkaiq/*.deb / || true
cp -rf /packages/rknpu2/*.tar / || true
if [ -d /usr/lib/firmware/rockchip ]; then
	echo -e "\033[36m Backup Rockchip firmware \033[0m"
	cp -a /usr/lib/firmware/rockchip /tmp/rockchip_backup
fi

echo -e "\033[36m Install camera packages \033[0m"
dpkg -i /packages/rkisp/*.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq
dpkg -i /packages/rkaiq/camera_engine_rkaiq_rk3576_arm64.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq

if [ -d /tmp/rockchip_backup ]; then
	echo -e "\033[36m Restore Rockchip firmware \033[0m"
	mkdir -p /usr/lib/firmware/
	cp -a /tmp/rockchip_backup /usr/lib/firmware/rockchip
	rm -rf /tmp/rockchip_backup
fi

echo -e "\033[36m Install WiFi/BT firmware - rkwifibt \033[0m"
${APT_INSTALL} /packages/rkwifibt/*.deb

echo -e "\033[36m Setup firmware symlinks \033[0m"
mkdir -p /system/etc /vendor/etc
ln -sf ../../usr/lib/firmware /system/etc/firmware
ln -sf /system/etc/firmware /vendor/etc/firmware

systemctl enable wifibt-init.service || true

echo -e "\033[36m Install Rockchip toolkit \033[0m"
${APT_INSTALL} /packages/rktoolkit/*.deb

echo -e "\033[36m Install Firefox \033[0m"
dpkg -i /packages/firefox/*.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq

if [ "$BUILD_VERSION" == "debug" ]; then
	echo -e "\033[36m Install glmark2 - GPU benchmark \033[0m"
	${APT_INSTALL} /packages/glmark2/*.deb
fi

echo -e "\033[36m Create users and groups \033[0m"
echo "localhost" > /etc/hostname
grep -q "localhost" /etc/hosts || echo "127.0.1.1 localhost" >> /etc/hosts
groupadd -f netdev
groupadd -f input || true
groupadd -f kvm || true
groupadd -f render || true
adduser --gecos lckfb --disabled-password lckfb
assert_ok "user lckfb must exist after adduser" id lckfb
usermod -aG sudo,adm,audio,video,disk,cdrom,plugdev,users,netdev,input,kvm,render lckfb
cp /etc/skel/.bashrc /home/lckfb/.bashrc
echo "export PATH=\$PATH:/sbin:/usr/sbin" | tee -a /home/lckfb/.bashrc
chown lckfb:lckfb -R /home/lckfb

systemctl daemon-reload || true

echo -e "\033[36m System configuration \033[0m"

echo -e "\033[36m Set motd banner \033[0m"
chmod -x /etc/update-motd.d/* 2>/dev/null || true
chmod +x /etc/update-motd.d/00-tspi 2>/dev/null || true

echo -e "\033[36m Set localtime \033[0m"
rm -f /etc/localtime
ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime

echo -e "\033[36m Create Xorg config directory \033[0m"
mkdir -p /etc/X11/xorg.conf.d

echo -e "\033[36m Configure locale \033[0m"
echo "LANG=en_US.UTF-8" > /etc/default/locale
locale-gen en_US.UTF-8 zh_CN.UTF-8 || true

echo -e "\033[36m Configure power management \033[0m"
sed -i "s/#HandlePowerKey=.*/HandlePowerKey=ignore/" /etc/systemd/logind.conf

echo -e "\033[36m Enable chrony for time synchronization \033[0m"
systemctl enable chrony || true

echo -e "\033[36m Hold all locally installed Rockchip/custom packages to prevent apt upgrade breakage \033[0m"
HOLD_PKGS="
librockchip-mpp1
librockchip-vpu0
rockchip-mpp-demos
librga2
libv4l-rkmpp
gstreamer1.0-rockchip1
libmali-bifrost-g52-g24p0-x11-wayland-gbm
libdrm2
libdrm-common
libdrm-cursor
camera-engine-rkaiq
camera-engine-rkisp
rktoolkit
rkwifibt-broadcom-firmware
rkwifibt-realtek-firmware
rkwifibt-dev-tools
firefox
"
for pkg in $HOLD_PKGS; do
	if dpkg -l "$pkg" 2>/dev/null | grep -q "^ii"; then
		apt-mark hold "$pkg" 2>/dev/null || true
	fi
done

if [ -d "/config/hooks" ]; then
	echo -e "\033[36m Executing hooks from config/hooks \033[0m"
	for hook in /config/hooks/*.sh; do
		if [ -f "$hook" ] && [ -x "$hook" ]; then
			hook_name=$(basename "$hook")
			echo "Executing hook: $hook_name"
			bash "$hook"
			hook_exit=$?
			if [ $hook_exit -eq 0 ]; then
				echo "Hook $hook_name completed successfully"
			else
				echo "Warning: Hook $hook_name failed with exit code $hook_exit"
			fi
		fi
	done
else
	echo -e "\033[36m No config/hooks directory found, skipping hooks \033[0m"
fi

if [ -d "/config/hooks/${UBUNTU_TARGET}" ]; then
	echo -e "\033[36m Executing desktop-specific hooks for ${UBUNTU_TARGET} \033[0m"
	for hook in /config/hooks/${UBUNTU_TARGET}/*.sh; do
		if [ -f "$hook" ] && [ -x "$hook" ]; then
			hook_name=$(basename "$hook")
			echo "Executing ${UBUNTU_TARGET} hook: $hook_name"
			bash "$hook"
			hook_exit=$?
			if [ $hook_exit -eq 0 ]; then
				echo "Hook $hook_name completed successfully"
			else
				echo "Warning: Hook $hook_name failed with exit code $hook_exit"
			fi
		fi
	done
fi

echo -e "\033[36m Fix shadow file permissions for PAM \033[0m"
chown root:shadow /etc/shadow
chmod 640 /etc/shadow

echo -e "\033[36m Setting user passwords \033[0m"
echo 'lckfb:lckfb' | chpasswd
echo 'root:root' | chpasswd

assert_ok "lckfb password hash must exist in /etc/shadow" grep -q "^lckfb:" /etc/shadow

echo "Verifying password hashes:"
grep "^lckfb:" /etc/shadow | cut -d: -f1-2
grep "^root:" /etc/shadow | cut -d: -f1-2

echo -e "\033[36m Configuring root login on serial console \033[0m"
echo "ttyFIQ0" >> /etc/securetty
echo "ttyS0" >> /etc/securetty

echo -e "\033[36m Fixing HDMI audio channel mapping errors \033[0m"
cat > /etc/modprobe.d/hdmi-audio.conf << 'HDMIAUDIO'
options snd_soc_hdmi_codec force_channels=2
HDMIAUDIO

setcap cap_net_raw+ep /usr/bin/ping || setcap cap_net_raw+ep /bin/ping || true

echo -e "\033[36m Disable unnecessary services \033[0m"
systemctl mask systemd-networkd-wait-online.service || true
systemctl mask wpa_supplicant-wired@.service || true
systemctl mask wpa_supplicant-nl80211@.service || true
systemctl mask wpa_supplicant@.service || true
systemctl mask whoopsie.path whoopsie.service 2>/dev/null || true

echo -e "\033[36m Configure Mali GPU - blacklist panfrost \033[0m"
cat > /etc/modprobe.d/blacklist-panfrost.conf << 'MALI'
blacklist panfrost
MALI

echo -e "\033[36m Configure GPU environment \033[0m"
if [ -e /usr/lib/aarch64-linux-gnu/libmali-bifrost-g52-g24p0-x11-wayland-gbm.so ]; then
	ln -sf libmali-bifrost-g52-g24p0-x11-wayland-gbm.so /usr/lib/aarch64-linux-gnu/libmali.so
fi

ln -rsf /usr/lib/*/libv4l2.so /usr/lib/ 2>/dev/null || true
if [ -e /usr/lib/aarch64-linux-gnu/ ]; then
	ln -Tsf lib /usr/lib64
fi

echo -e "\033[36m Final fix for broken dependencies \033[0m"
# Final attempt to fix any remaining issues
for i in 1 2 3; do
    echo "Final fix attempt $i..."
    dpkg --configure -a 2>&1 | tee /tmp/dpkg-final-$i.log || true
    apt-get -o Dpkg::Use-Pty=0 install -fyq 2>&1 | tee /tmp/apt-final-$i.log || true
    if ! dpkg -l | grep -q "^iU\|^iF"; then
        echo "All packages configured successfully"
        break
    fi
    sleep 2
done

if [ "$UBUNTU_TARGET" = "xubuntu" ]; then
	echo -e "\033[36m Xubuntu: Install local xserver packages \033[0m"

	echo -e "\033[36m Remove potentially conflicting high-version packages before downgrade \033[0m"
	apt-get -o Dpkg::Use-Pty=0 remove -yq xserver-xephyr xserver-xorg-dev || true

	echo -e "\033[36m Install xserver-xorg-dev dependencies \033[0m"
	${APT_INSTALL} mesa-common-dev libpixman-1-dev libxcvt-dev libxfont-dev libxkbfile-dev || true

	echo -e "\033[36m Install local xserver packages and hold \033[0m"
	dpkg -i --force-downgrade /packages/xserver/*.deb || true

	apt-mark hold xserver-xorg-core xserver-common xserver-xorg-legacy \
		xserver-xorg-input-all xserver-xorg-video-fbdev \
		xserver-xorg-video-amdgpu || true

	echo -e "\033[32m Xserver packages installed and held \033[0m"

	echo -e "\033[36m Xubuntu: Downgrade Mesa to Debian Bookworm 22.3.x for Mali compatibility \033[0m"
	# Ubuntu 24.04 ships Mesa 25.x with Panfrost causing crtc flip timeouts on Mali bifrost.
	# Debian Bookworm Mesa 22.3.x is compatible with the Mali blob driver.
	# libz3-4 is required by libllvm15 (Debian Bookworm) but not in Ubuntu 24.04 base
	# Install libz3-4 and libllvm15 explicitly before the full mesa batch to avoid
	# silent failure swallowing the dependency and breaking the entire mesa install
	${APT_INSTALL} libz3-4
	dpkg -i --force-downgrade /packages/mesa/libllvm15_*.deb
	dpkg -i --force-downgrade /packages/mesa/*.deb || apt-get -o Dpkg::Use-Pty=0 install -fyq

	apt-mark hold libgl1-mesa-dri libegl-mesa0 libgbm1 libglx-mesa0 libglapi-mesa \
		mesa-libgallium mesa-va-drivers mesa-vdpau-drivers mesa-vulkan-drivers || true

	echo -e "\033[32m Mesa downgraded to Debian Bookworm 22.3.x and held \033[0m"
fi

# DRI cleanup and LD_PRELOAD must run AFTER xserver/mesa downgrade to avoid being overwritten
if [ -d "/usr/lib/aarch64-linux-gnu/dri" ]; then
	if [ -e "/usr/bin/X" ]; then
		sed -i '2i\export LD_PRELOAD=/usr/lib/aarch64-linux-gnu/libdrm-cursor.so.1' /usr/bin/X
	fi
	cd /usr/lib/aarch64-linux-gnu/dri/
	cp kms_swrast_dri.so swrast_dri.so rockchip_dri.so / || true
	rm -f /usr/lib/aarch64-linux-gnu/dri/*.so
	mv /*.so /usr/lib/aarch64-linux-gnu/dri/ || true
	cd -
fi

# Enable the quiet kernel logging function
# Avoid congestion in the serial terminal caused by excessive dmesg logs
# Must run BEFORE the final dependency check which may exit 1
systemctl enable quiet-kernel-log.service || true
systemctl enable gpu-performance.service || true

# one final check for any broken packages after all installations and fixes
echo -e "\033[36m Final dependency resolution - this MUST succeed \033[0m"
for attempt in 1 2 3 4 5; do
    echo "Dependency fix attempt $attempt/5..."

    # Configure any pending packages
    dpkg --configure -a 2>&1 | tee /tmp/dpkg-final-configure-$attempt.log

    # Fix broken dependencies
    if apt-get -o Dpkg::Use-Pty=0 install -fyq 2>&1 | tee /tmp/apt-fix-final-$attempt.log; then
        echo -e "\033[32m Dependencies fixed successfully \033[0m"
        break
    fi

    # Check if there are still broken packages
    if dpkg -l | grep -q "^iU\|^iF"; then
        echo -e "\033[33m Still have broken packages, analyzing... \033[0m"
        dpkg -l | grep "^iU\|^iF" | tee /tmp/broken-packages-$attempt.txt

        if [ $attempt -eq 5 ]; then
            echo -e "\033[31m ERROR: Failed to fix dependencies after 5 attempts! \033[0m"
            echo -e "\033[31m Broken packages remain - image will be unusable! \033[0m"
            exit 1
        fi
    else
        echo -e "\033[32m All packages configured successfully \033[0m"
        break
    fi

    sleep 2
done

# disable apt timers to prevent issues during first boot
systemctl stop apt-daily.timer 2>/dev/null || true
systemctl disable apt-daily.timer 2>/dev/null || true
systemctl stop apt-daily-upgrade.timer 2>/dev/null || true
systemctl disable apt-daily-upgrade.timer 2>/dev/null || true

# disable PackageKit automatic refresh to prevent apt lock on first boot
systemctl stop packagekit-offline-update.service 2>/dev/null || true
systemctl disable packagekit-offline-update.service 2>/dev/null || true
# stop packagekit but don't mask it - user can still use gnome-software
systemctl stop packagekit.service 2>/dev/null || true

# set iptables-legacy For Docker
echo -e "\033[36m set iptables-legacy...... \033[0m"
${APT_INSTALL} iptables || true
update-alternatives --set iptables /usr/sbin/iptables-legacy || true
update-alternatives --set ip6tables /usr/sbin/ip6tables-legacy || true

# Show any remaining broken packages
echo "Checking for any remaining broken packages..."
dpkg -l | grep "^iU\|^iF" || echo "No broken packages found"

echo -e "\033[36m Cleanup \033[0m"
apt-get -o Dpkg::Use-Pty=0 autoremove -yq
apt-get -o Dpkg::Use-Pty=0 clean
rm /etc/apt/apt.conf.d/99-build-no-progress
rm -rf /var/lib/apt/lists/*
rm -rf /var/cache/apt/archives/*.deb
rm -rf /var/cache/debconf/*
rm -rf /packages/
rm -rf /config/

# time sync is important for apt and other operations, ensure it's enabled
timedatectl set-ntp true || true

echo -e "\033[36m Ubuntu Noble rootfs build complete! \033[0m"
