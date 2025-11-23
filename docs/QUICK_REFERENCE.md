# NTP Synchronization - Quick Reference

## Command Summary

### Configure Client Servers

```bash
# Copy and execute script on each server
scp scripts/client/configure_ntp_client.sh user@SERVER_IP:/tmp/
ssh user@SERVER_IP
sudo /tmp/configure_ntp_client.sh SERVER_NAME
```

### Verify All Servers

```bash
# From your local machine
./scripts/verify_ntp_sync.sh --all --report
```

---

## Task List by Server

### DNS Primary (192.168.20.10)
```bash
scp scripts/client/configure_ntp_client.sh user@192.168.20.10:/tmp/
ssh user@192.168.20.10
sudo /tmp/configure_ntp_client.sh DNS-Primary
```

### DNS Secondary (192.168.20.11)
```bash
scp scripts/client/configure_ntp_client.sh user@192.168.20.11:/tmp/
ssh user@192.168.20.11
sudo /tmp/configure_ntp_client.sh DNS-Secondary
```

### SMTP Server (192.168.20.20)
```bash
scp scripts/client/configure_ntp_client.sh user@192.168.20.20:/tmp/
ssh user@192.168.20.20
sudo /tmp/configure_ntp_client.sh SMTP-Server
```

### DHCP Server (192.168.20.50)
```bash
scp scripts/client/configure_ntp_client.sh user@192.168.20.50:/tmp/
ssh user@192.168.20.50
sudo /tmp/configure_ntp_client.sh DHCP-Server
```

---

## Post-Configuration Verification

### On each server:
```bash
chronyc sources        # View sources (* should appear on 192.168.20.30)
chronyc tracking       # View synchronization status
timedatectl status     # Verify "NTP service: active"
```

### On NTP server:
```bash
vagrant ssh ntp-server
ntp-clients            # View all connected clients
```

---

## Useful Commands

| Command | Description |
|---------|-------------|
| `chronyc sources` | View NTP sources |
| `chronyc tracking` | View synchronization status |
| `sudo chronyc makestep` | Force immediate synchronization |
| `timedatectl status` | View system status |
| `ntp-status` | View status (on NTP server) |
| `ntp-clients` | View clients (on NTP server) |

---

## Quick Troubleshooting

**Not synchronizing**
```bash
sudo systemctl restart chrony
sudo chronyc makestep
sleep 5
chronyc tracking
```

**Cannot reach NTP server**
```bash
ping 192.168.20.30
vagrant status ntp-server
vagrant up ntp-server  # if stopped
```

**High offset**
```bash
sudo chronyc makestep
sleep 10
chronyc tracking
```

---

## Success Indicators

**Correct synchronization:**
- `chronyc sources` shows `^*` next to 192.168.20.30
- `chronyc tracking` shows Reference ID: C0A81E1E
- Stratum: 4 (or lower)
- Offset: < 50ms
- `timedatectl status` shows "System clock synchronized: yes"

---

## Project Files

- `scripts/client/configure_ntp_client.sh` - Configure clients
- `scripts/verify_ntp_sync.sh` - Verify synchronization
- `docs/USAGE_GUIDE.md` - Complete guide with troubleshooting
- `README.md` - Project documentation

---

Esteban Gaviria Zambrano - A00396019
