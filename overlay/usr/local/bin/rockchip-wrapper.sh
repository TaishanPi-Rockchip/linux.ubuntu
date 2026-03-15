#!/bin/bash

LOGFILE="/var/log/rockchip-first-boot.log"
FIRST_BOOT_FLAG="/usr/local/first_boot_flag"

if [ ! -e "$FIRST_BOOT_FLAG" ]; then
    echo "========================================" | tee -a "$LOGFILE"
    echo "Rockchip First Boot Configuration" | tee -a "$LOGFILE"
    echo "Start time: $(date '+%Y-%m-%d %H:%M:%S')" | tee -a "$LOGFILE"
    echo "========================================" | tee -a "$LOGFILE"
    echo "" | tee -a "$LOGFILE"
    
    echo "[INFO] Starting first boot configuration..." | tee -a "$LOGFILE"
    echo "[INFO] Executing /etc/init.d/rockchip.sh with detailed logging" | tee -a "$LOGFILE"
    echo "[INFO] This will install packages and may take 2-5 minutes" | tee -a "$LOGFILE"
    echo "" | tee -a "$LOGFILE"
    
    START_TIME=$(date +%s)
    bash -x /etc/init.d/rockchip.sh 2>&1 | tee -a "$LOGFILE"
    EXIT_CODE=${PIPESTATUS[0]}
    END_TIME=$(date +%s)
    DURATION=$((END_TIME - START_TIME))
    
    echo "" | tee -a "$LOGFILE"
    echo "========================================" | tee -a "$LOGFILE"
    echo "First boot configuration completed" | tee -a "$LOGFILE"
    echo "Exit code: $EXIT_CODE" | tee -a "$LOGFILE"
    echo "Duration: ${DURATION} seconds" | tee -a "$LOGFILE"
    echo "End time: $(date '+%Y-%m-%d %H:%M:%S')" | tee -a "$LOGFILE"
    echo "========================================" | tee -a "$LOGFILE"
    
    exit $EXIT_CODE
else
    exec /etc/init.d/rockchip.sh
fi
