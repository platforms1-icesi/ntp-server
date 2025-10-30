#!/bin/bash

echo "=== Updating system ==="
apt-get update
apt-get upgrade -y

echo "=== Installing required packages ==="
export DEBIAN_FRONTEND=noninteractive

apt-get install -y \
    chrony \
    tcpdump \
    net-tools \
    curl \
    wget

unset DEBIAN_FRONTEND

echo "=== Configuring Chrony NTP Server ==="
# Backup original config
cp /etc/chrony/chrony.conf /etc/chrony/chrony.conf.backup

# Copy custom configuration
cp /vagrant/configurations/chrony.conf /etc/chrony/chrony.conf

echo "=== Setting up permissions ==="
chown root:root /etc/chrony/chrony.conf
chmod 644 /etc/chrony/chrony.conf

echo "=== Configuring firewall ==="
# Allow NTP traffic
ufw allow 123/udp

echo "=== Enabling and starting Chrony ==="
systemctl enable chrony
systemctl restart chrony

echo "=== Creating utility scripts ==="

# Script to view NTP status
cat > /usr/local/bin/ntp-status << 'EOFSCRIPT'
#!/bin/bash
echo "=== NTP Server Status ==="
echo ""
echo "Service Status:"
systemctl status chrony --no-pager
echo ""
echo "Current Sources:"
chronyc sources -v
echo ""
echo "Tracking Info:"
chronyc tracking
EOFSCRIPT
chmod +x /usr/local/bin/ntp-status

# Script to view NTP clients
cat > /usr/local/bin/ntp-clients << 'EOFSCRIPT'
#!/bin/bash
echo "=== NTP Clients ==="
chronyc clients
EOFSCRIPT
chmod +x /usr/local/bin/ntp-clients

# Script to view detailed stats
cat > /usr/local/bin/ntp-stats << 'EOFSCRIPT'
#!/bin/bash
echo "=== NTP Statistics ==="
echo ""
echo "Source Statistics:"
chronyc sourcestats -v
echo ""
echo "Activity:"
chronyc activity
EOFSCRIPT
chmod +x /usr/local/bin/ntp-stats

# Script to restart NTP
cat > /usr/local/bin/ntp-restart << 'EOFSCRIPT'
#!/bin/bash
echo "=== Restarting NTP Server ==="
systemctl restart chrony
sleep 2
systemctl status chrony --no-pager
EOFSCRIPT
chmod +x /usr/local/bin/ntp-restart

# Script to capture NTP traffic
cat > /usr/local/bin/ntp-capture << 'EOFSCRIPT'
#!/bin/bash
INTERFACE=${1:-enp0s8}
echo "=== Capturing NTP traffic on $INTERFACE ==="
echo "File: /tmp/ntp-capture-$(date +%Y%m%d-%H%M%S).pcap"
echo "Press Ctrl+C to stop"
tcpdump -i $INTERFACE -w /tmp/ntp-capture-$(date +%Y%m%d-%H%M%S).pcap port 123
EOFSCRIPT
chmod +x /usr/local/bin/ntp-capture

# Script to sync time manually
cat > /usr/local/bin/ntp-sync << 'EOFSCRIPT'
#!/bin/bash
echo "=== Forcing NTP Synchronization ==="
chronyc makestep
sleep 2
chronyc tracking
EOFSCRIPT
chmod +x /usr/local/bin/ntp-sync

echo "=== Waiting for initial synchronization ==="
sleep 10

echo "=== Verifying configuration ==="
# Show tracking info
chronyc tracking

# Show sources
chronyc sources

echo ""
echo "=============================================="
echo "  NTP SERVER SUCCESSFULLY CONFIGURED"
echo "=============================================="
echo ""
echo "Useful commands:"
echo "  ntp-status       - View server status and sources"
echo "  ntp-clients      - View connected clients"
echo "  ntp-stats        - View detailed statistics"
echo "  ntp-restart      - Restart NTP service"
echo "  ntp-capture      - Capture NTP traffic"
echo "  ntp-sync         - Force time synchronization"
echo ""
echo "Important files:"
echo "  /etc/chrony/chrony.conf     - Configuration"
echo "  /var/log/chrony/            - Logs"
echo ""
echo "Server IP: 192.168.20.30"
echo "Serving networks: 192.168.10.0/24, 192.168.20.0/24, 192.168.30.0/24"
echo ""
echo "To verify from another server:"
echo "  chronyc -h 192.168.20.30 tracking"
echo "  ntpdate -q 192.168.20.30"
echo ""
