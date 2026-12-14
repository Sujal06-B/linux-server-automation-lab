#!/usr/bin/env bash
#3.2 Deliverable 2: Server Health & Security Audit Script (scripts/server_audit.sh)


#!/usr/bin/env bash

set -euo pipefail

touch server.log
LOG_FILE="Server_Health.report"

TIMESTAMP=$(date "+%Y-%m-%d %H:%M:%S")
{
 echo "=========================================="
 echo "SERVER AUDIT REPORT - $TIMESTAMP"
 echo "=========================================="
 echo "--- Host & Uptime ---"
 uptime
 echo "--- Memory Usage (MB) ---"
 free -m
 echo "--- Disk Usage ---"
 df -h --total | grep -E "Filesystem|total|^/dev"
 echo "--- Listening Ports (TCP/UDP) ---"
 ss -tulpn
 echo "--- Failed Systemd Units ---"
 systemctl --failed --no-pager || true
 echo ""
} >> "$LOG_FILE" 2>&1


# 3.3 Deliverable 3: Schedule with Cron

