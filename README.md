# NTP Server Project

Network Time Protocol (NTP) server implementation using Chrony for the Platform Administration I Final Project.

## Description

This project deploys a complete NTP server using Vagrant and Chrony, designed to synchronize time for all equipment in the network infrastructure. It includes automated client configuration scripts and verification tools for enterprise-grade time synchronization.

## Features

- **NTP Server with Chrony**: Modern and efficient NTP implementation
- **Public pool synchronization**: Syncs with global NTP pool servers (0-3.pool.ntp.org)
- **Internal network service**: Serves time to VLANs 10, 20, and 30
- **Automated client configuration**: Scripts for automatic setup of client servers
- **Verification and monitoring**: Tools for checking synchronization status
- **Detailed logging**: Tracking, statistics, and measurements
- **High precision**: Configured for minimal time offsets

## Prerequisites

- VirtualBox 6.0 or higher
- Vagrant 2.2 or higher
- Host machine with at least 512MB available RAM
- Internet connection (for NTP pool synchronization)

## Network Configuration

**NTP Server:**
- **IP Address**: 192.168.20.30
- **VLAN**: 20 (Servers)
- **Gateway**: 192.168.20.1
- **Protocol/Port**: UDP 123

**Allowed networks:**
- 192.168.10.0/24 (Administration)
- 192.168.20.0/24 (Servers)
- 192.168.30.0/24 (Clients)

## Project Structure

```
ntp-server/
├── Vagrantfile                           # Vagrant configuration
├── configurations/
│   └── chrony.conf                       # Chrony server configuration
├── scripts/
│   ├── provision_ntp_server.sh           # Server provisioning script
│   ├── verify_ntp_sync.sh                # Synchronization verification tool
│   └── client/
│       └── configure_ntp_client.sh       # Client configuration automation
├── docs/
│   ├── USAGE_GUIDE.md                    # Comprehensive usage documentation
│   └── QUICK_REFERENCE.md                # Quick command reference
└── README.md                             # This file
```

## Quick Start

### 1. Deploy NTP Server

```bash
# Clone the repository
git clone https://github.com/platforms1-icesi/ntp-server.git
cd ntp-server

# Start the NTP server
vagrant up

# Access the server
vagrant ssh ntp-server

# Verify status
ntp-status
```

### 2. Configure Client Servers

```bash
# Grant execution permissions
chmod +x scripts/client/configure_ntp_client.sh

# Copy to client server
scp scripts/client/configure_ntp_client.sh user@192.168.20.10:/tmp/

# Execute on client
ssh user@192.168.20.10
sudo /tmp/configure_ntp_client.sh DNS-Primary
```

Repeat for all client servers (DNS Secondary, SMTP, DHCP).

### 3. Verify Synchronization

```bash
# Grant execution permissions
chmod +x scripts/verify_ntp_sync.sh

# Verify all servers
./scripts/verify_ntp_sync.sh --all

# Generate HTML report
./scripts/verify_ntp_sync.sh --all --report
```

## Server Management Commands

Once deployed, the NTP server includes these utility commands:

| Command | Description |
|---------|-------------|
| `ntp-status` | Display general server status and sources |
| `ntp-clients` | List clients that have queried the server |
| `ntp-stats` | Show detailed statistics |
| `ntp-restart` | Restart the Chrony service |
| `ntp-capture` | Capture NTP traffic for analysis |
| `ntp-sync` | Force manual synchronization |

## Verification Commands

### On the NTP Server

```bash
vagrant ssh ntp-server

# View upstream sources
chronyc sources

# View synchronization status
chronyc tracking

# View connected clients
chronyc clients
```

### On Client Servers

```bash
# View NTP sources
chronyc sources

# View synchronization status
chronyc tracking

# View system time status
timedatectl status
```

### From Remote Host

```bash
# Query the NTP server
ntpdate -q 192.168.20.30

# Or using chronyc
chronyc -h 192.168.20.30 tracking
```

## Client Integration

### Automated Configuration (Recommended)

The `scripts/client/configure_ntp_client.sh` script automates client setup:

**Features:**
- Installs Chrony automatically
- Creates backup of existing configuration
- Configures internal NTP server (192.168.20.30) as preferred source
- Adds public pools as fallback
- Verifies synchronization post-configuration
- Displays detailed status information

**Usage:**

```bash
# Copy script to client server
scp scripts/client/configure_ntp_client.sh user@CLIENT_IP:/tmp/

# Connect to client server
ssh user@CLIENT_IP

# Execute the script (optionally specify server name)
sudo /tmp/configure_ntp_client.sh [SERVER_NAME]
```

**Example:**

```bash
sudo /tmp/configure_ntp_client.sh DNS-Primary
```

### Manual Configuration

If preferred, configure clients manually:

```bash
# Install Chrony
sudo apt-get install chrony -y

# Edit configuration
sudo nano /etc/chrony/chrony.conf

# Add the following line
server 192.168.20.30 iburst prefer

# Restart service
sudo systemctl restart chrony
```

### Cisco Router Configuration

```cisco
configure terminal
ntp server 192.168.20.30
clock timezone COT -5
exit
```

## Monitoring and Reports

### Verification Script

The `scripts/verify_ntp_sync.sh` tool provides comprehensive synchronization verification:

**Features:**
- Verifies local or remote server synchronization
- Checks network connectivity
- Validates offset and stratum values
- Generates professional HTML reports
- Configurable alert thresholds
- Continuous monitoring support

**Usage:**

```bash
# Verify local server
./scripts/verify_ntp_sync.sh

# Verify all configured servers
./scripts/verify_ntp_sync.sh --all

# Generate HTML report
./scripts/verify_ntp_sync.sh --all --report

# Verify specific server
./scripts/verify_ntp_sync.sh --server 192.168.20.10

# Continuous monitoring
watch -n 60 './scripts/verify_ntp_sync.sh --local'
```

Reports are saved to `./ntp_reports/` directory.

## Important Files and Locations

### On NTP Server

| File | Location | Purpose |
|------|----------|---------|
| Main configuration | `/etc/chrony/chrony.conf` | Chrony server configuration |
| Drift file | `/var/lib/chrony/chrony.drift` | System clock drift data |
| Logs directory | `/var/log/chrony/` | Server logs (tracking, statistics, measurements) |
| Management scripts | `/usr/local/bin/ntp-*` | Server management utilities |

### On Client Servers

| File | Location | Purpose |
|------|----------|---------|
| Configuration | `/etc/chrony/chrony.conf` | Chrony client configuration |
| Backup directory | `/etc/chrony/backups/` | Configuration backups |
| Logs | `/var/log/chrony/` | Client synchronization logs |

## Troubleshooting

### Server Not Synchronizing

```bash
# Verify internet connectivity
ping 0.pool.ntp.org

# Check service status
sudo systemctl status chrony

# View logs
sudo journalctl -u chrony -n 50

# Force synchronization
sudo ntp-sync

# Restart service if needed
sudo systemctl restart chrony
```

### Clients Cannot Query Server

```bash
# Verify NTP server is running
vagrant status ntp-server

# Check firewall rules
sudo ufw status

# Allow NTP traffic
sudo ufw allow 123/udp

# Verify service
sudo systemctl status chrony
```

### High Offset Values

```bash
# Force immediate clock adjustment
sudo chronyc makestep

# Wait and verify
sleep 5
chronyc tracking

# Check if offset improved
chronyc sources -v
```

For comprehensive troubleshooting, see [docs/USAGE_GUIDE.md](./docs/USAGE_GUIDE.md#troubleshooting).

## Customization

### Modify NTP Pools

Edit `configurations/chrony.conf`:

```conf
# Use Colombia-specific pools
pool co.pool.ntp.org iburst

# Or use regional pools
pool south-america.pool.ntp.org iburst
```

### Adjust Allowed Networks

Edit `configurations/chrony.conf`:

```conf
# Add additional networks
allow 10.0.0.0/8
allow 172.16.0.0/12
```

### Configure Alert Thresholds

Edit `scripts/verify_ntp_sync.sh`:

```bash
MAX_OFFSET_MS=100      # Maximum acceptable offset (milliseconds)
MAX_OFFSET_WARNING=50  # Warning threshold (milliseconds)
```

## Documentation

### Project Documentation

- **Complete usage guide**: [docs/USAGE_GUIDE.md](./docs/USAGE_GUIDE.md)
- **Quick reference**: [docs/QUICK_REFERENCE.md](./docs/QUICK_REFERENCE.md)
- **Main documentation**: This file (README.md)

### Submission Recommendations

Include in your final project submission:

1. **Network diagram** showing NTP server location and client connections
2. **Screenshots**:
   - `ntp-status` output on NTP server
   - `chronyc sources` output on client servers
   - `chronyc clients` output on NTP server
   - Generated HTML report
3. **Configuration table** with all servers (IP, Stratum, Offset, Status)
4. **Explanation** of NTP importance in infrastructure:
   - Log synchronization across servers
   - Authentication and security certificates (timestamp validation)
   - DNS with accurate TTLs
   - DHCP lease synchronization
   - Simplified troubleshooting and debugging

## Infrastructure Importance

Accurate time synchronization is critical for:

- **Log correlation**: Analyzing events across multiple servers
- **Security**: Certificate validation and Kerberos authentication
- **Transactions**: Database consistency and distributed systems
- **Compliance**: Meeting regulatory requirements for time accuracy
- **Network services**: DNS caching, DHCP leases, session management
- **Debugging**: Troubleshooting issues with accurate timestamps

## Author

Esteban Gaviria Zambrano - A00396019

Universidad Icesi - Platform Administration I - Final Project

## References

- [Chrony Documentation](https://chrony.tuxfamily.org/documentation.html)
- [NTP Pool Project](https://www.pool.ntp.org/en/)
- [RFC 5905 - Network Time Protocol Version 4](https://tools.ietf.org/html/rfc5905)
- [Red Hat - Configuring NTP Using Chrony](https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/8/html/configuring_basic_system_settings/using-chrony-to-configure-ntp)
