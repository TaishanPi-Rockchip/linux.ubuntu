#!/bin/bash
set -e

echo "Running post-install hook..."

echo "Ensuring all required groups exist..."
DEFGROUPS="adm,dialout,cdrom,audio,dip,video,plugdev,bluetooth,pulse-access,sudo,systemd-journal,netdev,staff,render,input,kvm,users,disk"
IFS=','
for group in $DEFGROUPS; do
	if ! getent group "$group" > /dev/null 2>&1; then
		echo "Creating group: $group"
		groupadd "$group"
	fi
done
unset IFS

echo "Configuring sudo for passwordless access..."
SUDOEXISTS="$(awk '$1 == "%sudo" { print $1 }' /etc/sudoers 2>/dev/null || true)"
if [ -z "$SUDOEXISTS" ]; then
	echo "# Members of the sudo group may gain root privileges" >> /etc/sudoers
	echo "%sudo	ALL=(ALL) NOPASSWD: ALL" >> /etc/sudoers
else
	sed -i -e '/\%sudo/ c \%sudo	ALL=(ALL) NOPASSWD: ALL' /etc/sudoers
fi

echo "Optimizing systemd logging (reduce boot spam)..."
sed -i 's/#LogLevel=info/LogLevel=warning/' /etc/systemd/system.conf
sed -i 's/#LogTarget=journal-or-kmsg/LogTarget=journal/' /etc/systemd/system.conf

echo "Configuring SSH host key generation on first boot..."
cat > /etc/systemd/system/ssh-keygen-firstboot.service << 'SSHKEY'
[Unit]
Description=Generate SSH host keys on first boot
ConditionPathExists=!/etc/ssh/ssh_host_rsa_key
Before=ssh.service
After=systemd-remount-fs.service

[Service]
Type=oneshot
ExecStartPre=/bin/sh -c 'systemctl stop ssh.socket 2>/dev/null || true'
ExecStart=/usr/sbin/dpkg-reconfigure -f noninteractive openssh-server
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
SSHKEY

systemctl enable ssh-keygen-firstboot.service

echo "Post-install hook complete"
