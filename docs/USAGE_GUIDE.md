# NTP Client Configuration and Verification Guide

## Table of Contents

1. [Overview](#overview)
2. [Client Configuration Script](#client-configuration-script)
3. [Verification Script](#verification-script)
4. [Complete Implementation Process](#complete-implementation-process)
5. [Troubleshooting](#troubleshooting)
6. [Reference Commands](#reference-commands)

---

## Overview

This project includes two main scripts for managing NTP synchronization across your infrastructure:

| Script | Purpose | Execution Location |
|--------|---------|-------------------|
| `configure_ntp_client.sh` | Configure a server as NTP client | Each client server (DNS, SMTP, DHCP) |
| `verify_ntp_sync.sh` | Verify synchronization status | Any server or local machine |

---

## Client Configuration Script

### Description

`scripts/client/configure_ntp_client.sh` automates Chrony configuration on your servers to synchronize with the internal NTP server (192.168.20.30).

### Features

- Automatically installs Chrony
- Creates backup of existing configuration
- Configures internal NTP server as preferred source
- Adds public pools as fallback
- Verifies synchronization after configuration
- Displays detailed status information

### Usage

#### Option 1: Direct Execution on Server

```bash
# 1. Copy script to server (using scp, sftp, or any method)
scp scripts/client/configure_ntp_client.sh user@192.168.20.10:/tmp/

# 2. Connect to server
ssh user@192.168.20.10

# 3. Grant execution permissions
chmod +x /tmp/configure_ntp_client.sh

# 4. Execute as root
sudo /tmp/configure_ntp_client.sh

# 5. (Optional) Specify server name
sudo /tmp/configure_ntp_client.sh DNS-Primary
```

#### Option 2: Remote Execution via SSH

```bash
# Execute directly on remote server
cat scripts/client/configure_ntp_client.sh | ssh user@192.168.20.10 'sudo bash -s -- DNS-Primary'
```

### Configuration Details

The script performs the following actions:

1. **Pre-checks**
   - Verifies root privileges
   - Tests network connectivity to NTP server
   - Updates package list

2. **Installation**
   - Installs Chrony if not present
   - Creates backup directory at `/etc/chrony/backups`
   - Backs up existing configuration

3. **Configuration**
   - Sets 192.168.20.30 as preferred NTP server
   - Adds public pools as fallback
   - Configures drift file and logging
   - Sets system clock adjustment parameters

4. **Verification**
   - Restarts Chrony service
   - Waits for initial synchronization
   - Displays sources and tracking information
   - Validates synchronization status

### Configuration File Template

The script generates a Chrony configuration with:

```conf
# Primary NTP Server (Internal)
server 192.168.20.30 iburst prefer minpoll 4 maxpoll 6

# Fallback NTP Servers (Public Pools)
pool 0.pool.ntp.org iburst minpoll 6 maxpoll 10
pool 1.pool.ntp.org iburst minpoll 6 maxpoll 10
pool co.pool.ntp.org iburst minpoll 6 maxpoll 10

# System Configuration
makestep 1.0 3
rtcsync
driftfile /var/lib/chrony/chrony.drift
logdir /var/log/chrony
log measurements statistics tracking
```

---

## Verification Script

### Description

`scripts/verify_ntp_sync.sh` verifies NTP synchronization status on one or multiple servers.

### Features

- Verifies local or remote servers
- Checks network connectivity
- Validates offset and stratum
- Displays NTP sources
- Generates professional HTML reports
- Alert system with configurable thresholds

### Usage Options

```bash
# Display help
./scripts/verify_ntp_sync.sh --help

# Verify local server only
./scripts/verify_ntp_sync.sh

# Verify all configured servers
./scripts/verify_ntp_sync.sh --all

# Verify specific server
./scripts/verify_ntp_sync.sh --server 192.168.20.10

# Generate HTML report
./scripts/verify_ntp_sync.sh --all --report

# Verbose mode
./scripts/verify_ntp_sync.sh --verbose

# Continuous monitoring (updates every 60 seconds)
watch -n 60 './scripts/verify_ntp_sync.sh --local'
```

### Server Configuration

Edit the script to add or modify servers (line 23):

```bash
declare -A SERVERS=(
    ["192.168.20.10"]="DNS-Primary"
    ["192.168.20.11"]="DNS-Secondary"
    ["192.168.20.20"]="SMTP-Server"
    ["192.168.20.30"]="NTP-Server"
    ["192.168.20.50"]="DHCP-Server"
)
```

### Alert Thresholds

Modify thresholds in lines 31-32:

```bash
MAX_OFFSET_MS=100      # Maximum acceptable offset (ms)
MAX_OFFSET_WARNING=50  # Warning threshold (ms)
```

### HTML Report

The generated HTML report includes:

- Visual dashboard with general metrics
- Server status with color coding
- Offset, stratum, and last synchronization charts
- Detailed view per server
- Professional format ready for documentation

Report location: `./ntp_reports/ntp_report_YYYYMMDD_HHMMSS.html`

---

## Complete Implementation Process

### Step 1: Prepare Scripts

```bash
# In your local machine (where you cloned the repo)
cd ntp-server

# Grant execution permissions
chmod +x scripts/client/configure_ntp_client.sh
chmod +x scripts/verify_ntp_sync.sh
```

### Step 2: Configure Each Client Server

Repeat this process for each server (DNS Primary, DNS Secondary, SMTP, DHCP):

```bash
# DNS Primary Server (192.168.20.10)
scp scripts/client/configure_ntp_client.sh user@192.168.20.10:/tmp/
ssh user@192.168.20.10
sudo /tmp/configure_ntp_client.sh DNS-Primary

# DNS Secondary Server (192.168.20.11)
scp scripts/client/configure_ntp_client.sh user@192.168.20.11:/tmp/
ssh user@192.168.20.11
sudo /tmp/configure_ntp_client.sh DNS-Secondary

# SMTP Server (192.168.20.20)
scp scripts/client/configure_ntp_client.sh user@192.168.20.20:/tmp/
ssh user@192.168.20.20
sudo /tmp/configure_ntp_client.sh SMTP-Server

# DHCP Server (192.168.20.50)
scp scripts/client/configure_ntp_client.sh user@192.168.20.50:/tmp/
ssh user@192.168.20.50
sudo /tmp/configure_ntp_client.sh DHCP-Server
```

### Step 3: Verify Synchronization

```bash
# Verify all servers
./scripts/verify_ntp_sync.sh --all

# Generate HTML report for documentation
./scripts/verify_ntp_sync.sh --all --report
```

### Step 4: Individual Server Verification

On each server, execute:

```bash
# View general status
chronyc tracking

# View NTP sources
chronyc sources -v

# View statistics
chronyc sourcestats

# View system status
timedatectl status

# Force immediate synchronization (if needed)
sudo chronyc makestep
```

### Step 5: Verify Clients from NTP Server

```bash
# Connect to NTP server
vagrant ssh ntp-server

# View connected clients
ntp-clients

# Or directly
chronyc clients

# Expected output:
# Hostname                      NTP   Drop Int IntL Last     Cmd   Drop Int  Last
# ===============================================================================
# 192.168.20.10                   4      0   6    -    12       0      0   -     -
# 192.168.20.11                   3      0   6    -     8       0      0   -     -
# 192.168.20.20                   5      0   6    -    15       0      0   -     -
# 192.168.20.50                   2      0   6    -    10       0      0   -     -
```

---

## Troubleshooting

### Issue: "Cannot reach NTP server"

**Cause:** Network connectivity problems.

**Solution:**

```bash
# Verify connectivity
ping 192.168.20.30

# Verify NTP server is running
vagrant status ntp-server

# If not running
vagrant up ntp-server

# Verify firewall on NTP server
vagrant ssh ntp-server
sudo ufw status
sudo ufw allow 123/udp
```

### Issue: "Chrony not synchronizing"

**Cause:** Service may be misconfigured or lack internet access.

**Solution:**

```bash
# Restart service
sudo systemctl restart chrony

# View logs
sudo journalctl -u chrony -n 50

# Force synchronization
sudo chronyc makestep

# Verify configuration
cat /etc/chrony/chrony.conf | grep server
```

### Issue: "High offset"

**Cause:** Server clock is significantly out of sync.

**Solution:**

```bash
# Force clock adjustment (may require several attempts)
sudo chronyc makestep

# Wait and verify
sleep 5
chronyc tracking

# If persists, verify NTP server is synchronized
ssh user@192.168.20.30 'chronyc tracking'
```

### Issue: "Server configured but not synchronized yet"

**Cause:** Normal during first minutes after configuration.

**Solution:**

```bash
# Wait a few minutes (Chrony needs time to select best source)
# Verify every minute
watch -n 60 'chronyc sources'

# After 5-10 minutes should show * next to NTP server
```

### Issue: "Stratum 10 on NTP server"

**Cause:** NTP server cannot reach external pools.

**Solution:**

```bash
# On NTP server
vagrant ssh ntp-server

# Verify internet connectivity
ping 0.pool.ntp.org

# Check if servers are responding
chronyc sources -v

# Force synchronization
sudo ntp-sync

# Wait and verify
sleep 30
chronyc tracking
```

### Issue: "Permission denied" when executing scripts

**Solution:**

```bash
# Grant execution permissions
chmod +x scripts/client/configure_ntp_client.sh
chmod +x scripts/verify_ntp_sync.sh

# Execute with sudo if necessary
sudo ./scripts/client/configure_ntp_client.sh
```

---

## Reference Commands

### On NTP Server (192.168.20.30)

```bash
vagrant ssh ntp-server
ntp-status           # View general status
ntp-clients          # View connected clients
ntp-sync             # Force synchronization
chronyc sources -v   # View detailed sources
chronyc tracking     # View tracking info
```

### On Client Servers

```bash
chronyc sources              # View NTP sources
chronyc tracking             # View synchronization status
chronyc sourcestats          # View statistics
sudo chronyc makestep        # Force clock adjustment
timedatectl status           # View system status
sudo systemctl status chrony # View service status
```

### Log Verification

```bash
# Chrony logs
sudo journalctl -u chrony -f

# Specific Chrony logs
sudo tail -f /var/log/chrony/tracking.log
sudo tail -f /var/log/chrony/statistics.log
sudo tail -f /var/log/chrony/measurements.log
```

---

## Continuous Monitoring

### Option 1: Watch Command

```bash
# Monitor status every 60 seconds
watch -n 60 'chronyc tracking && echo "" && chronyc sources'
```

### Option 2: Cron Job

```bash
# Add to crontab for hourly verification
crontab -e

# Add this line
0 * * * * /path/to/scripts/verify_ntp_sync.sh --all --report > /dev/null 2>&1
```

### Option 3: Monitoring Script

```bash
#!/bin/bash
# monitor_ntp.sh

while true; do
    clear
    echo "=== NTP Monitoring ==="
    echo "Time: $(date)"
    echo ""
    chronyc tracking
    echo ""
    chronyc sources
    sleep 60
done
```

---

## Project Documentation

For your final project documentation, include:

1. **Screenshots:**
   - Output of `ntp-status` on NTP server
   - Output of `chronyc sources` on each client server
   - Output of `chronyc clients` on NTP server
   - Generated HTML report

2. **Configuration table:**

   | Server | IP | Stratum | Offset | NTP Source | Status |
   |--------|-----|---------|--------|------------|--------|
   | NTP Server | 192.168.20.30 | 3 | +0.1ms | pool.ntp.org | OK |
   | DNS Primary | 192.168.20.10 | 4 | +2.3ms | 192.168.20.30 | OK |
   | DNS Secondary | 192.168.20.11 | 4 | +1.8ms | 192.168.20.30 | OK |
   | SMTP Server | 192.168.20.20 | 4 | -0.5ms | 192.168.20.30 | OK |
   | DHCP Server | 192.168.20.50 | 4 | +3.1ms | 192.168.20.30 | OK |

3. **Importance explanation:**
   - Log synchronization across servers
   - Authentication and certificates (correct timestamps)
   - DNS with precise TTLs
   - DHCP with synchronized leases
   - Facilitated troubleshooting

---

## Author

Esteban Gaviria Zambrano - A00396019

Universidad Icesi - Platform Administration I - Final Project

---

## References

- [Chrony Documentation](https://chrony.tuxfamily.org/documentation.html)
- [NTP Pool Project](https://www.pool.ntp.org/en/)
- [RFC 5905 - Network Time Protocol Version 4](https://tools.ietf.org/html/rfc5905)
- [Red Hat - Configuring NTP Using chrony](https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/8/html/configuring_basic_system_settings/using-chrony-to-configure-ntp)
