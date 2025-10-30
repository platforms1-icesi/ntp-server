# NTP Server Project - Vagrant

NTP (Network Time Protocol) server using Chrony for the Platform Administration I Final Project.

## Description

This project deploys a complete NTP server using Vagrant and Chrony, designed to synchronize time for all equipment in the network infrastructure.

## Features

- **NTP Server with Chrony**: Modern and efficient NTP server
- **Synchronization with public pool**: Syncs with 0-3.pool.ntp.org
- **Service for internal networks**: Allows queries from VLANs 10, 20, and 30
- **Utility scripts**: Simplified commands for management and monitoring
- **Detailed logs**: Tracking, statistics, and measurements
- **High precision**: Configured for minimal offsets

## Prerequisites

- VirtualBox 6.0 or higher
- Vagrant 2.2 or higher
- Host machine with at least 512MB available RAM
- Internet connection (for NTP pool synchronization)

## Network Configuration

**NTP Server:**
- **IP**: 192.168.20.30
- **VLAN**: 20 (Servers)
- **Gateway**: 192.168.20.1
- **Port**: UDP 123

**Networks allowed to query:**
- 192.168.10.0/24 (Administration)
- 192.168.20.0/24 (Servers)
- 192.168.30.0/24 (Clients)

## Quick Installation

```bash
# 1. Clone the repository
git clone https://github.com/platforms1-icesi/ntp-server.git 
cd ntp-server

# 2. Start the server
vagrant up

# 3. Access the server
vagrant ssh ntp-server

# 4. Verify status
ntp-status
```

## Project Structure

```
ntp-server/
├── Vagrantfile                      # Vagrant configuration
├── configurations/
│   └── chrony.conf                  # Chrony configuration
├── scripts/
│   └── provision_ntp_server.sh      # Provisioning script
└── README.md                        # This file
```

## Management Commands

Once deployed, the server includes these utility commands:

| Command | Description |
|---------|-------------|
| `ntp-status` | View general server status |
| `ntp-clients` | View clients that have queried |
| `ntp-stats` | Detailed statistics |
| `ntp-restart` | Restart the service |
| `ntp-capture` | Capture NTP traffic |
| `ntp-sync` | Force manual synchronization |

## Verification

### On the NTP server:

```bash
vagrant ssh ntp-server

# View upstream sources
chronyc sources

# View synchronization status
chronyc tracking

# View clients
chronyc clients
```

### From another server:

```bash
# Query the NTP server
ntpdate -q 192.168.20.30

# Or with chronyc
chronyc tracking -h 192.168.20.30
```

## Integration with Other Servers

### Configure a Linux client:

```bash
# Install chrony
sudo apt-get install chrony -y

# Add to /etc/chrony/chrony.conf file:
server 192.168.20.30 iburst prefer

# Restart
sudo systemctl restart chrony
```

### Configure Cisco router:

```cisco
configure terminal
ntp server 192.168.20.30
clock timezone COT -5
exit
```

## Important Files

| File | Location | Purpose |
|------|----------|---------|
| Configuration | `/etc/chrony/chrony.conf` | Main Chrony config |
| Drift file | `/var/lib/chrony/chrony.drift` | Clock drift |
| Logs | `/var/log/chrony/` | Server logs |
| Scripts | `/usr/local/bin/ntp-*` | Management utilities |

## Troubleshooting

### Server not synchronizing:

```bash
# Verify connectivity
ping 0.pool.ntp.org

# View logs
sudo journalctl -u chrony -n 50

# Force synchronization
sudo ntp-sync
```

### Clients cannot query:

```bash
# Verify firewall
sudo ufw status

# Allow NTP traffic
sudo ufw allow 123/udp

# Verify service
sudo systemctl status chrony
```

## Customization

### Change NTP pools:

Edit `configurations/chrony.conf`:

```conf
# Use Colombia pools
pool co.pool.ntp.org iburst
```

### Modify allowed networks:

Edit `configurations/chrony.conf`:

```conf
# Add more networks
allow 10.0.0.0/8
```

## Documentation for the Project

Include in your submission:

- Network diagram showing NTP server location
- Screenshots of `chronyc sources` and `chronyc tracking`
- Evidence of other servers synchronizing
- Table with server configuration
- Explanation of NTP importance in the infrastructure


## Author

Esteban Gaviria Zambrano - A00396019

## References

- [Chrony Documentation](https://chrony.tuxfamily.org/)
- [NTP Pool Project](https://www.pool.ntp.org/)
- [RFC 5905 - NTP v4](https://tools.ietf.org/html/rfc5905)