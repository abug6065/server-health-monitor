# 🖥️ Server Health Monitor

> Bash script to monitor CPU, Memory, and Disk utilization on Linux/GCP VMs with threshold alerting

## 📌 Background

In my production SRE role at Tarento Technologies, I manage GCP virtual machines running critical services. I built this script to automate server health checks across multiple VMs — previously done manually by SSHing into each server.

The script runs every 5 minutes via cron and helps catch disk space issues and memory pressure proactively before they cause production incidents.

## ⚙️ What It Does

| Check | Threshold | Action |
|---|---|---|
| CPU Utilization | > 85% | Log + Email alert + Top processes |
| Memory Usage | > 85% | Log + Email alert + Top processes |
| Disk Usage | > 85% | Log + Email alert + Largest dirs |
| Load Average | > CPU count | Log + Email alert |

## 🚀 How to Use

```bash
# Make executable
chmod +x server_health_monitor.sh

# Run manually
./server_health_monitor.sh

# Schedule via cron every 5 minutes
crontab -e
*/5 * * * * /opt/scripts/server_health_monitor.sh
```

## 📋 Sample Output
====== Server Health Check — prod-vm-01 — 2026-07-27 14:30:00 ======
--- CPU ---

[OK]       CPU usage is 42%
--- Memory ---

[WARNING]  Memory usage is 78%
--- Disk ---

[CRITICAL] Disk / is 87% full — threshold: 85%

ALERT SENT: Disk Space Critical

## 🏷️ Tags

`bash` `shell-scripting` `linux` `gcp` `sre` `monitoring` `devops` `cron` `automation`
