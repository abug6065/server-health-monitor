#!/bin/bash
# =============================================================================
# Server Health Monitor
# Author  : Abubakar Khan G
# Purpose : Monitor CPU, Memory, and Disk utilization on GCP Linux VMs
#           and trigger alerts when thresholds are breached
# Usage   : ./server_health_monitor.sh
#           Cron: */5 * * * * /opt/scripts/server_health_monitor.sh
# =============================================================================

set -e
set -o pipefail

LOG_FILE="/var/log/server_health.log"
ALERT_EMAIL="ops-team@company.com"
HOSTNAME=$(hostname)
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

CPU_THRESHOLD=85
MEM_THRESHOLD=85
DISK_THRESHOLD=85

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m'

log() {
  echo "[$TIMESTAMP] $1" | tee -a "$LOG_FILE"
}

send_alert() {
  local subject="$1"
  local message="$2"
  echo "$message" | mail -s "ALERT [$HOSTNAME]: $subject" "$ALERT_EMAIL" 2>/dev/null || true
  log "ALERT SENT: $subject"
}

check_cpu() {
  CPU_IDLE=$(top -bn1 | grep "Cpu(s)" | awk '{print $8}' | cut -d'%' -f1 | tr -d ' ')
  CPU_USAGE=$(echo "100 - $CPU_IDLE" | bc 2>/dev/null || echo "0")
  CPU_USAGE=${CPU_USAGE%.*}
  log "CPU Usage   : ${CPU_USAGE}%"
  if [ "$CPU_USAGE" -gt "$CPU_THRESHOLD" ] 2>/dev/null; then
    echo -e "${RED}[CRITICAL] CPU usage is ${CPU_USAGE}%${NC}"
    send_alert "High CPU Usage" "CPU usage on $HOSTNAME is ${CPU_USAGE}%\nTimestamp: $TIMESTAMP"
    ps aux --sort=-%cpu | head -6 | tail -5 | tee -a "$LOG_FILE"
  elif [ "$CPU_USAGE" -gt 70 ] 2>/dev/null; then
    echo -e "${YELLOW}[WARNING]  CPU usage is ${CPU_USAGE}%${NC}"
  else
    echo -e "${GREEN}[OK]       CPU usage is ${CPU_USAGE}%${NC}"
  fi
}

check_memory() {
  TOTAL_MEM=$(free -m | awk '/Mem:/ {print $2}')
  USED_MEM=$(free -m | awk '/Mem:/ {print $3}')
  FREE_MEM=$(free -m | awk '/Mem:/ {print $4}')
  MEM_USAGE=$(free | awk '/Mem:/ {printf "%.0f", $3/$2 * 100}')
  log "Memory Usage: ${MEM_USAGE}% (Used: ${USED_MEM}MB / Total: ${TOTAL_MEM}MB)"
  if [ "$MEM_USAGE" -gt "$MEM_THRESHOLD" ]; then
    echo -e "${RED}[CRITICAL] Memory usage is ${MEM_USAGE}%${NC}"
    send_alert "High Memory Usage" "Memory usage on $HOSTNAME is ${MEM_USAGE}%\nTimestamp: $TIMESTAMP"
    ps aux --sort=-%mem | head -6 | tail -5 | tee -a "$LOG_FILE"
  elif [ "$MEM_USAGE" -gt 70 ]; then
    echo -e "${YELLOW}[WARNING]  Memory usage is ${MEM_USAGE}%${NC}"
  else
    echo -e "${GREEN}[OK]       Memory usage is ${MEM_USAGE}%${NC}"
  fi
}

check_disk() {
  log "Disk Usage:"
  while IFS= read -r line; do
    DISK_USAGE=$(echo "$line" | awk '{print $5}' | cut -d'%' -f1)
    MOUNT_POINT=$(echo "$line" | awk '{print $6}')
    USED=$(echo "$line" | awk '{print $3}')
    AVAILABLE=$(echo "$line" | awk '{print $4}')
    log "  $MOUNT_POINT : ${DISK_USAGE}% used"
    if [ "$DISK_USAGE" -gt "$DISK_THRESHOLD" ]; then
      echo -e "${RED}[CRITICAL] Disk $MOUNT_POINT is ${DISK_USAGE}% full${NC}"
      send_alert "Disk Space Critical" "Disk $MOUNT_POINT on $HOSTNAME is ${DISK_USAGE}% full\nTimestamp: $TIMESTAMP"
    elif [ "$DISK_USAGE" -gt 70 ]; then
      echo -e "${YELLOW}[WARNING]  Disk $MOUNT_POINT is ${DISK_USAGE}% full${NC}"
    else
      echo -e "${GREEN}[OK]       Disk $MOUNT_POINT is ${DISK_USAGE}% full${NC}"
    fi
  done < <(df -h --output=source,size,used,avail,pcent,target | grep -v "tmpfs\|udev\|Filesystem" | tail -n +2)
}

check_load() {
  CPU_COUNT=$(nproc)
  LOAD_1=$(cat /proc/loadavg | awk '{print $1}')
  log "Load Average: 1min=$LOAD_1 | CPU cores=$CPU_COUNT"
  LOAD_INT=${LOAD_1%.*}
  if [ "$LOAD_INT" -gt "$CPU_COUNT" ]; then
    echo -e "${RED}[CRITICAL] Load average (${LOAD_1}) exceeds CPU count (${CPU_COUNT})${NC}"
    send_alert "High Load Average" "Load average on $HOSTNAME is $LOAD_1\nTimestamp: $TIMESTAMP"
  else
    echo -e "${GREEN}[OK]       Load average: ${LOAD_1} (CPUs: ${CPU_COUNT})${NC}"
  fi
}

main() {
  log "====== Server Health Check Started on $HOSTNAME ======"
  echo "====== Server Health Check — $HOSTNAME — $TIMESTAMP ======"
  check_cpu
  check_memory
  check_disk
  check_load
  log "====== Server Health Check Completed ======"
}

main "$@"
