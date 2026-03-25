#!/bin/bash -e
### BEGIN INIT INFO
# Provides:          S10hdmi_color
# Required-Start:
# Required-Stop:
# Default-Start:
# Default-Stop:
# Short-Description: Fix HDMI color format for Xubuntu
# Description:       Set HDMI color_format to RGB for correct desktop colors
### END INIT INFO

which modetest || exit 0

case "$1" in
	start)
		HDMI_CONNECTOR=$(modetest -M rockchip -c 2>/dev/null | grep "connected.*HDMI" | awk '{print $1}' | head -1)
		if [ -n "$HDMI_CONNECTOR" ]; then
			modetest -M rockchip -a -w ${HDMI_CONNECTOR}:color_format:0 &>/dev/null || true
		fi
		;;
	stop)
		;;
	restart|reload)
		;;
	*)
		echo "Usage: $0 {start|stop|restart}"
		exit 1
esac

exit $?
