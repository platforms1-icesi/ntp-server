#!/bin/bash

################################################################################
# NTP Client Configuration Script
# Universidad Icesi - Plataformas I - Final Project
#
# This script configures a Linux server to synchronize time with the
# internal NTP server (192.168.20.30)
#
# Usage: sudo ./configure_ntp_client.sh [SERVER_NAME]
# Example: sudo ./configure_ntp_client.sh DNS-Primary
################################################################################

# Configuration
NTP_SERVER="192.168.20.30"
SERVER_NAME="${1:-$(hostname)}"
BACKUP_DIR="/etc/chrony/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

################################################################################
# Helper Functions
################################################################################

print_header() {
    echo -e "${BLUE}============================================${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}============================================${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}ℹ $1${NC}"
}

check_root() {
    if [ "$EUID" -ne 0 ]; then
        print_error "Este script debe ejecutarse como root (usa sudo)"
        exit 1
    fi
}

check_network() {
    print_info "Verificando conectividad con el servidor NTP..."
    if ping -c 3 -W 5 $NTP_SERVER &> /dev/null; then
        print_success "Conectividad con $NTP_SERVER: OK"
        return 0
    else
        print_error "No se puede alcanzar el servidor NTP en $NTP_SERVER"
        print_info "Verifica la configuración de red antes de continuar"
        read -p "¿Deseas continuar de todos modos? (s/n): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Ss]$ ]]; then
            exit 1
        fi
    fi
}

################################################################################
# Main Installation
################################################################################

main() {
    print_header "CONFIGURACIÓN DE CLIENTE NTP"
    echo -e "Servidor: ${GREEN}$SERVER_NAME${NC}"
    echo -e "NTP Server: ${GREEN}$NTP_SERVER${NC}"
    echo -e "Fecha: $(date)"
    echo ""

    # Check if running as root
    check_root

    # Check network connectivity
    check_network

    # Update package list
    print_info "Actualizando lista de paquetes..."
    apt-get update -qq
    print_success "Lista de paquetes actualizada"

    # Install chrony
    print_info "Instalando Chrony..."
    if dpkg -l | grep -q chrony; then
        print_info "Chrony ya está instalado"
    else
        export DEBIAN_FRONTEND=noninteractive
        apt-get install -y chrony &> /dev/null
        unset DEBIAN_FRONTEND
        print_success "Chrony instalado correctamente"
    fi

    # Create backup directory
    mkdir -p "$BACKUP_DIR"

    # Backup original configuration
    if [ -f /etc/chrony/chrony.conf ]; then
        print_info "Creando backup de la configuración actual..."
        cp /etc/chrony/chrony.conf "$BACKUP_DIR/chrony.conf.$TIMESTAMP"
        print_success "Backup creado en $BACKUP_DIR/chrony.conf.$TIMESTAMP"
    fi

    # Create new configuration
    print_info "Configurando Chrony para usar el servidor NTP interno..."

    cat > /etc/chrony/chrony.conf <<EOF
################################################################################
# Chrony NTP Client Configuration
# Server: $SERVER_NAME
# Configured: $(date)
# Managed by: configure_ntp_client.sh
################################################################################

# ============================================
# PRIMARY NTP SERVER (Internal)
# ============================================
# Local NTP server - highest priority
server $NTP_SERVER iburst prefer minpoll 4 maxpoll 6

# ============================================
# FALLBACK NTP SERVERS (Public Pools)
# ============================================
# Global public pools as backup
pool 0.pool.ntp.org iburst minpoll 6 maxpoll 10
pool 1.pool.ntp.org iburst minpoll 6 maxpoll 10

# Colombia pool (geographically closer)
pool co.pool.ntp.org iburst minpoll 6 maxpoll 10

# ============================================
# DRIFT FILE
# ============================================
# File to record the rate at which the system clock gains/loses time
driftfile /var/lib/chrony/chrony.drift

# ============================================
# SYSTEM CLOCK ADJUSTMENTS
# ============================================
# Allow the system clock to be stepped in the first three updates
# if its offset is larger than 1 second
makestep 1.0 3

# Enable kernel synchronization of the real-time clock (RTC)
rtcsync

# ============================================
# LOGGING
# ============================================
# Log directory
logdir /var/log/chrony

# Types of logs to keep
log measurements statistics tracking

# ============================================
# SECURITY
# ============================================
# Specify the command port (for chronyc)
bindcmdaddress 127.0.0.1
bindcmdaddress ::1

# ============================================
# PERFORMANCE
# ============================================
# Maximum memory for client log
clientloglimit 100000

# ============================================
# LEAP SECONDS
# ============================================
# Get leap second data from system timezone
leapsectz right/UTC

# ============================================
# NOTES
# ============================================
# Server name: $SERVER_NAME
# Primary NTP: $NTP_SERVER (Internal)
# Configuration date: $(date)
#
# Useful commands:
#   chronyc sources      - View time sources
#   chronyc tracking     - View synchronization status
#   chronyc sourcestats  - View source statistics
#   timedatectl status   - View system time status
################################################################################
EOF

    print_success "Configuración de Chrony creada"

    # Set permissions
    chown root:root /etc/chrony/chrony.conf
    chmod 644 /etc/chrony/chrony.conf

    # Enable and restart chrony
    print_info "Habilitando y reiniciando el servicio Chrony..."
    systemctl enable chrony &> /dev/null
    systemctl restart chrony
    print_success "Servicio Chrony reiniciado"

    # Wait for synchronization
    print_info "Esperando sincronización inicial (10 segundos)..."
    sleep 10

    # Verify configuration
    print_header "VERIFICACIÓN DE CONFIGURACIÓN"

    echo ""
    echo -e "${BLUE}Estado del servicio:${NC}"
    systemctl status chrony --no-pager | grep -E "Active:|Loaded:"

    echo ""
    echo -e "${BLUE}Fuentes NTP:${NC}"
    chronyc sources

    echo ""
    echo -e "${BLUE}Estado de sincronización:${NC}"
    chronyc tracking

    echo ""
    echo -e "${BLUE}Estado del sistema:${NC}"
    timedatectl status | grep -E "System clock|NTP service|Local time"

    # Check if synchronized with internal server
    echo ""
    if chronyc sources | grep -q "$NTP_SERVER"; then
        if chronyc sources | grep "$NTP_SERVER" | grep -q "^\^[\*\+]"; then
            print_success "Servidor sincronizado correctamente con $NTP_SERVER"
        else
            print_info "Servidor configurado para usar $NTP_SERVER (sincronización en progreso)"
        fi
    else
        print_error "No se detectó el servidor NTP $NTP_SERVER en las fuentes"
    fi

    # Summary
    print_header "INSTALACIÓN COMPLETADA"
    echo ""
    echo -e "Servidor: ${GREEN}$SERVER_NAME${NC}"
    echo -e "NTP Server: ${GREEN}$NTP_SERVER${NC}"
    echo -e "Configuración: ${GREEN}/etc/chrony/chrony.conf${NC}"
    echo -e "Logs: ${GREEN}/var/log/chrony/${NC}"
    echo -e "Backup: ${GREEN}$BACKUP_DIR/chrony.conf.$TIMESTAMP${NC}"
    echo ""
    echo -e "${YELLOW}Comandos útiles:${NC}"
    echo "  chronyc sources -v       - Ver fuentes NTP detalladas"
    echo "  chronyc tracking         - Ver estado de sincronización"
    echo "  chronyc sourcestats      - Ver estadísticas de fuentes"
    echo "  sudo chronyc makestep    - Forzar sincronización inmediata"
    echo "  timedatectl status       - Ver estado del sistema"
    echo "  sudo systemctl status chrony - Ver estado del servicio"
    echo ""
    echo -e "${GREEN}✓ Configuración completada exitosamente${NC}"
    echo ""
}

# Execute main function
main "$@"
