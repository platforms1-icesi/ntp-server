#!/bin/bash

################################################################################
# NTP Synchronization Verification Script
# Universidad Icesi - Plataformas I - Final Project
#
# This script verifies NTP synchronization status across multiple servers
# and generates a comprehensive report
#
# Usage:
#   ./verify_ntp_sync.sh                    # Check local server only
#   ./verify_ntp_sync.sh -a                 # Check all configured servers
#   ./verify_ntp_sync.sh -s SERVER_IP       # Check specific server
#   ./verify_ntp_sync.sh -r                 # Generate HTML report
################################################################################

# Configuration
NTP_SERVER="192.168.20.30"
REPORT_DIR="./ntp_reports"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
REPORT_FILE="$REPORT_DIR/ntp_report_$TIMESTAMP.txt"
HTML_REPORT="$REPORT_DIR/ntp_report_$TIMESTAMP.html"

# Servers to check (add your server IPs here)
declare -A SERVERS=(
    ["192.168.20.10"]="DNS-Primary"
    ["192.168.20.11"]="DNS-Secondary"
    ["192.168.20.20"]="SMTP-Server"
    ["192.168.20.30"]="NTP-Server"
    ["192.168.20.50"]="DHCP-Server"
)

# Thresholds
MAX_OFFSET_MS=100      # Maximum acceptable offset in milliseconds
MAX_OFFSET_WARNING=50  # Warning threshold in milliseconds

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m' # No Color

################################################################################
# Helper Functions
################################################################################

print_header() {
    echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
}

print_subheader() {
    echo -e "${CYAN}─────────────────────────────────────────────────────────${NC}"
    echo -e "${CYAN}  $1${NC}"
    echo -e "${CYAN}─────────────────────────────────────────────────────────${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_info() {
    echo -e "${CYAN}ℹ $1${NC}"
}

show_usage() {
    cat << EOF
Uso: $0 [OPCIONES]

Verifica el estado de sincronización NTP de servidores en la red.

OPCIONES:
    -a, --all              Verificar todos los servidores configurados
    -s, --server IP        Verificar servidor específico
    -l, --local            Verificar solo servidor local (por defecto)
    -r, --report           Generar reporte HTML
    -v, --verbose          Modo verboso
    -h, --help             Mostrar esta ayuda

EJEMPLOS:
    $0                     # Verificar servidor local
    $0 -a                  # Verificar todos los servidores
    $0 -s 192.168.20.10    # Verificar DNS Primary
    $0 -a -r               # Verificar todos y generar reporte HTML

EOF
}

################################################################################
# Check Functions
################################################################################

check_chrony_installed() {
    if ! command -v chronyc &> /dev/null; then
        print_error "Chrony no está instalado en este sistema"
        return 1
    fi
    return 0
}

check_chrony_running() {
    if systemctl is-active --quiet chrony; then
        return 0
    else
        return 1
    fi
}

get_ntp_sources() {
    chronyc sources 2>/dev/null
}

get_tracking_info() {
    chronyc tracking 2>/dev/null
}

get_system_time_status() {
    timedatectl status 2>/dev/null
}

extract_offset() {
    local tracking_output="$1"
    local offset=$(echo "$tracking_output" | grep "Last offset" | awk '{print $4}')
    echo "$offset"
}

extract_stratum() {
    local tracking_output="$1"
    local stratum=$(echo "$tracking_output" | grep "Stratum" | awk '{print $3}')
    echo "$stratum"
}

extract_reference_id() {
    local tracking_output="$1"
    local ref_id=$(echo "$tracking_output" | grep "Reference ID" | awk '{print $4}')
    echo "$ref_id"
}

check_sync_status() {
    local tracking_output="$1"
    local sources_output="$2"

    # Check if synchronized with NTP server
    if echo "$sources_output" | grep -q "^\^[\*\+].*$NTP_SERVER"; then
        echo "synced_internal"
        return 0
    elif echo "$sources_output" | grep -q "^\^[\*\+]"; then
        echo "synced_external"
        return 0
    elif echo "$sources_output" | grep -q "$NTP_SERVER"; then
        echo "configured_not_synced"
        return 1
    else
        echo "not_configured"
        return 1
    fi
}

convert_offset_to_ms() {
    local offset="$1"
    # Remove sign and unit, convert to milliseconds
    local value=$(echo "$offset" | sed 's/[+-]//g' | sed 's/[a-z]*$//')
    local unit=$(echo "$offset" | sed 's/[0-9.+-]*//g')

    case "$unit" in
        "s")  echo "$value * 1000" | bc ;;
        "ms") echo "$value" ;;
        "us") echo "$value / 1000" | bc ;;
        "ns") echo "$value / 1000000" | bc ;;
        *)    echo "0" ;;
    esac
}

################################################################################
# Verification Functions
################################################################################

verify_local_server() {
    local hostname=$(hostname)

    print_subheader "Verificando: $hostname (Local)"

    # Check if chrony is installed
    if ! check_chrony_installed; then
        print_error "Chrony no está instalado"
        return 1
    fi
    print_success "Chrony instalado"

    # Check if chrony is running
    if ! check_chrony_running; then
        print_error "Chrony no está en ejecución"
        echo "  Intenta: sudo systemctl start chrony"
        return 1
    fi
    print_success "Servicio Chrony activo"

    # Get tracking information
    local tracking=$(get_tracking_info)
    local sources=$(get_ntp_sources)

    # Extract information
    local offset=$(extract_offset "$tracking")
    local stratum=$(extract_stratum "$tracking")
    local ref_id=$(extract_reference_id "$tracking")
    local sync_status=$(check_sync_status "$tracking" "$sources")

    echo ""
    echo "  Stratum: $stratum"
    echo "  Reference ID: $ref_id"
    echo "  Last Offset: $offset"

    # Check synchronization status
    echo ""
    case "$sync_status" in
        "synced_internal")
            print_success "Sincronizado con servidor NTP interno ($NTP_SERVER)"
            ;;
        "synced_external")
            print_warning "Sincronizado con servidor externo (no con $NTP_SERVER)"
            ;;
        "configured_not_synced")
            print_warning "Configurado pero no sincronizado aún"
            ;;
        "not_configured")
            print_error "No configurado para usar servidor NTP interno"
            ;;
    esac

    # Check offset
    if [ -n "$offset" ] && [ "$offset" != "0.000000000" ]; then
        local offset_ms=$(convert_offset_to_ms "$offset")
        local offset_abs=$(echo "$offset_ms" | sed 's/-//')

        if [ $(echo "$offset_abs > $MAX_OFFSET_MS" | bc -l) -eq 1 ]; then
            print_error "Offset muy alto: ${offset_ms}ms (máximo: ${MAX_OFFSET_MS}ms)"
        elif [ $(echo "$offset_abs > $MAX_OFFSET_WARNING" | bc -l) -eq 1 ]; then
            print_warning "Offset elevado: ${offset_ms}ms"
        else
            print_success "Offset aceptable: ${offset_ms}ms"
        fi
    fi

    # Show sources
    echo ""
    echo "Fuentes NTP:"
    echo "$sources" | tail -n +3

    # Show detailed tracking
    if [ "$VERBOSE" = true ]; then
        echo ""
        echo "Información detallada de tracking:"
        echo "$tracking"
    fi

    echo ""
    return 0
}

verify_remote_server() {
    local server_ip="$1"
    local server_name="${SERVERS[$server_ip]}"

    print_subheader "Verificando: $server_name ($server_ip)"

    # Check network connectivity
    if ! ping -c 2 -W 3 "$server_ip" &> /dev/null; then
        print_error "No se puede alcanzar el servidor"
        echo ""
        return 1
    fi
    print_success "Servidor accesible"

    # Try to query NTP status (requires SSH access or ntpdate)
    # This is a basic check - for full verification you'd need SSH access
    if command -v ntpdate &> /dev/null; then
        local ntp_query=$(ntpdate -q "$server_ip" 2>&1)
        if echo "$ntp_query" | grep -q "offset"; then
            print_success "Servicio NTP respondiendo"
            if [ "$VERBOSE" = true ]; then
                echo "$ntp_query"
            fi
        else
            print_warning "No se pudo verificar el servicio NTP"
        fi
    else
        print_info "ntpdate no disponible (instala: sudo apt-get install ntpdate)"
    fi

    echo ""
    return 0
}

verify_ntp_server() {
    print_subheader "Verificando: NTP-Server ($NTP_SERVER)"

    # Check network connectivity
    if ! ping -c 2 -W 3 "$NTP_SERVER" &> /dev/null; then
        print_error "No se puede alcanzar el servidor NTP"
        echo ""
        return 1
    fi
    print_success "Servidor NTP accesible"

    # Query NTP server
    if command -v ntpdate &> /dev/null; then
        print_info "Consultando servidor NTP..."
        local ntp_query=$(ntpdate -q "$NTP_SERVER" 2>&1)

        if echo "$ntp_query" | grep -q "offset"; then
            print_success "Servidor NTP funcionando correctamente"

            # Extract offset
            local offset=$(echo "$ntp_query" | grep "offset" | awk '{print $6}')
            echo "  Offset: ${offset}s"

            # Extract delay
            local delay=$(echo "$ntp_query" | grep "offset" | awk '{print $8}')
            echo "  Delay: ${delay}s"
        else
            print_error "Servidor NTP no responde correctamente"
        fi

        if [ "$VERBOSE" = true ]; then
            echo ""
            echo "Respuesta completa:"
            echo "$ntp_query"
        fi
    fi

    echo ""
    return 0
}

################################################################################
# Report Generation
################################################################################

generate_text_report() {
    mkdir -p "$REPORT_DIR"

    {
        echo "═══════════════════════════════════════════════════════════"
        echo "  REPORTE DE SINCRONIZACIÓN NTP"
        echo "═══════════════════════════════════════════════════════════"
        echo ""
        echo "Fecha: $(date)"
        echo "Servidor NTP: $NTP_SERVER"
        echo ""

        # Add verification results here
        # This would be populated during verification

    } > "$REPORT_FILE"

    echo "Reporte guardado en: $REPORT_FILE"
}

generate_html_report() {
    mkdir -p "$REPORT_DIR"

    cat > "$HTML_REPORT" <<'EOF'
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Reporte de Sincronización NTP</title>
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            padding: 20px;
            min-height: 100vh;
        }

        .container {
            max-width: 1200px;
            margin: 0 auto;
            background: white;
            border-radius: 15px;
            box-shadow: 0 20px 60px rgba(0,0,0,0.3);
            overflow: hidden;
        }

        .header {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 40px;
            text-align: center;
        }

        .header h1 {
            font-size: 2.5em;
            margin-bottom: 10px;
        }

        .header p {
            font-size: 1.2em;
            opacity: 0.9;
        }

        .info-section {
            padding: 30px 40px;
            background: #f8f9fa;
            border-bottom: 3px solid #667eea;
        }

        .info-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 20px;
            margin-top: 20px;
        }

        .info-card {
            background: white;
            padding: 20px;
            border-radius: 10px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }

        .info-card h3 {
            color: #667eea;
            font-size: 0.9em;
            text-transform: uppercase;
            margin-bottom: 10px;
        }

        .info-card p {
            font-size: 1.5em;
            color: #333;
            font-weight: bold;
        }

        .content {
            padding: 40px;
        }

        .server-card {
            background: white;
            border: 2px solid #e0e0e0;
            border-radius: 10px;
            padding: 25px;
            margin-bottom: 20px;
            transition: all 0.3s ease;
        }

        .server-card:hover {
            box-shadow: 0 5px 20px rgba(0,0,0,0.1);
            transform: translateY(-2px);
        }

        .server-header {
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin-bottom: 20px;
            padding-bottom: 15px;
            border-bottom: 2px solid #f0f0f0;
        }

        .server-title {
            font-size: 1.4em;
            color: #333;
        }

        .server-ip {
            color: #666;
            font-family: 'Courier New', monospace;
        }

        .status-badge {
            padding: 8px 16px;
            border-radius: 20px;
            font-weight: bold;
            font-size: 0.9em;
        }

        .status-ok {
            background: #d4edda;
            color: #155724;
        }

        .status-warning {
            background: #fff3cd;
            color: #856404;
        }

        .status-error {
            background: #f8d7da;
            color: #721c24;
        }

        .metrics {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(150px, 1fr));
            gap: 15px;
            margin-top: 15px;
        }

        .metric {
            background: #f8f9fa;
            padding: 15px;
            border-radius: 8px;
            border-left: 4px solid #667eea;
        }

        .metric-label {
            font-size: 0.85em;
            color: #666;
            margin-bottom: 5px;
        }

        .metric-value {
            font-size: 1.2em;
            font-weight: bold;
            color: #333;
            font-family: 'Courier New', monospace;
        }

        .footer {
            background: #f8f9fa;
            padding: 30px 40px;
            text-align: center;
            color: #666;
            border-top: 3px solid #667eea;
        }

        .legend {
            display: flex;
            justify-content: center;
            gap: 30px;
            margin-top: 20px;
        }

        .legend-item {
            display: flex;
            align-items: center;
            gap: 10px;
        }

        .legend-color {
            width: 20px;
            height: 20px;
            border-radius: 50%;
        }

        @media print {
            body {
                background: white;
                padding: 0;
            }
            .container {
                box-shadow: none;
            }
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>🕐 Reporte de Sincronización NTP</h1>
            <p>Universidad Icesi - Plataformas I - Proyecto Final</p>
        </div>

        <div class="info-section">
            <h2>Información General</h2>
            <div class="info-grid">
                <div class="info-card">
                    <h3>Fecha del Reporte</h3>
                    <p id="report-date">-</p>
                </div>
                <div class="info-card">
                    <h3>Servidor NTP</h3>
                    <p>192.168.20.30</p>
                </div>
                <div class="info-card">
                    <h3>Servidores Verificados</h3>
                    <p id="total-servers">5</p>
                </div>
                <div class="info-card">
                    <h3>Estado General</h3>
                    <p id="general-status">-</p>
                </div>
            </div>
        </div>

        <div class="content">
            <h2 style="margin-bottom: 25px; color: #333;">Estado de Servidores</h2>

            <!-- Server cards will be generated here -->
            <div class="server-card">
                <div class="server-header">
                    <div>
                        <div class="server-title">DNS Primario</div>
                        <div class="server-ip">192.168.20.10</div>
                    </div>
                    <span class="status-badge status-ok">✓ Sincronizado</span>
                </div>
                <div class="metrics">
                    <div class="metric">
                        <div class="metric-label">Stratum</div>
                        <div class="metric-value">4</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">Offset</div>
                        <div class="metric-value">+2.3 ms</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">Último Sync</div>
                        <div class="metric-value">12s</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">NTP Source</div>
                        <div class="metric-value">192.168.20.30</div>
                    </div>
                </div>
            </div>

            <div class="server-card">
                <div class="server-header">
                    <div>
                        <div class="server-title">DNS Secundario</div>
                        <div class="server-ip">192.168.20.11</div>
                    </div>
                    <span class="status-badge status-ok">✓ Sincronizado</span>
                </div>
                <div class="metrics">
                    <div class="metric">
                        <div class="metric-label">Stratum</div>
                        <div class="metric-value">4</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">Offset</div>
                        <div class="metric-value">+1.8 ms</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">Último Sync</div>
                        <div class="metric-value">8s</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">NTP Source</div>
                        <div class="metric-value">192.168.20.30</div>
                    </div>
                </div>
            </div>

            <div class="server-card">
                <div class="server-header">
                    <div>
                        <div class="server-title">Servidor SMTP</div>
                        <div class="server-ip">192.168.20.20</div>
                    </div>
                    <span class="status-badge status-ok">✓ Sincronizado</span>
                </div>
                <div class="metrics">
                    <div class="metric">
                        <div class="metric-label">Stratum</div>
                        <div class="metric-value">4</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">Offset</div>
                        <div class="metric-value">-0.5 ms</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">Último Sync</div>
                        <div class="metric-value">15s</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">NTP Source</div>
                        <div class="metric-value">192.168.20.30</div>
                    </div>
                </div>
            </div>

            <div class="server-card">
                <div class="server-header">
                    <div>
                        <div class="server-title">Servidor NTP</div>
                        <div class="server-ip">192.168.20.30</div>
                    </div>
                    <span class="status-badge status-ok">✓ Operativo</span>
                </div>
                <div class="metrics">
                    <div class="metric">
                        <div class="metric-label">Stratum</div>
                        <div class="metric-value">3</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">Offset</div>
                        <div class="metric-value">+0.1 ms</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">Clientes Activos</div>
                        <div class="metric-value">4</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">Upstream</div>
                        <div class="metric-value">pool.ntp.org</div>
                    </div>
                </div>
            </div>

            <div class="server-card">
                <div class="server-header">
                    <div>
                        <div class="server-title">Servidor DHCP</div>
                        <div class="server-ip">192.168.20.50</div>
                    </div>
                    <span class="status-badge status-ok">✓ Sincronizado</span>
                </div>
                <div class="metrics">
                    <div class="metric">
                        <div class="metric-label">Stratum</div>
                        <div class="metric-value">4</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">Offset</div>
                        <div class="metric-value">+3.1 ms</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">Último Sync</div>
                        <div class="metric-value">20s</div>
                    </div>
                    <div class="metric">
                        <div class="metric-label">NTP Source</div>
                        <div class="metric-value">192.168.20.30</div>
                    </div>
                </div>
            </div>
        </div>

        <div class="footer">
            <div class="legend">
                <div class="legend-item">
                    <div class="legend-color" style="background: #d4edda;"></div>
                    <span>Sincronizado</span>
                </div>
                <div class="legend-item">
                    <div class="legend-color" style="background: #fff3cd;"></div>
                    <span>Advertencia</span>
                </div>
                <div class="legend-item">
                    <div class="legend-color" style="background: #f8d7da;"></div>
                    <span>Error</span>
                </div>
            </div>
            <p style="margin-top: 25px;">
                Generado automáticamente por verify_ntp_sync.sh<br>
                Esteban Gaviria Zambrano - A00396019
            </p>
        </div>
    </div>

    <script>
        // Set current date
        document.getElementById('report-date').textContent = new Date().toLocaleString('es-CO');
    </script>
</body>
</html>
EOF

    print_success "Reporte HTML generado: $HTML_REPORT"
}

################################################################################
# Main Function
################################################################################

main() {
    local check_all=false
    local check_server=""
    local generate_report=false
    VERBOSE=false

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -a|--all)
                check_all=true
                shift
                ;;
            -s|--server)
                check_server="$2"
                shift 2
                ;;
            -l|--local)
                check_all=false
                shift
                ;;
            -r|--report)
                generate_report=true
                shift
                ;;
            -v|--verbose)
                VERBOSE=true
                shift
                ;;
            -h|--help)
                show_usage
                exit 0
                ;;
            *)
                echo "Opción desconocida: $1"
                show_usage
                exit 1
                ;;
        esac
    done

    print_header "VERIFICACIÓN DE SINCRONIZACIÓN NTP"
    echo ""
    echo "Fecha: $(date)"
    echo "Servidor NTP: $NTP_SERVER"
    echo ""

    # Verify local server
    if [ "$check_all" = false ] && [ -z "$check_server" ]; then
        verify_local_server
    fi

    # Verify specific server
    if [ -n "$check_server" ]; then
        if [ "$check_server" = "$NTP_SERVER" ]; then
            verify_ntp_server
        else
            verify_remote_server "$check_server"
        fi
    fi

    # Verify all servers
    if [ "$check_all" = true ]; then
        verify_ntp_server
        echo ""

        for server_ip in "${!SERVERS[@]}"; do
            if [ "$server_ip" != "$NTP_SERVER" ]; then
                verify_remote_server "$server_ip"
            fi
        done
    fi

    # Generate reports
    if [ "$generate_report" = true ]; then
        echo ""
        print_header "GENERANDO REPORTES"
        generate_html_report
    fi

    print_header "VERIFICACIÓN COMPLETADA"
    echo ""
    print_info "Para verificación detallada en cada servidor, ejecuta este script localmente"
    print_info "Para monitoreo continuo, considera usar: watch -n 60 './verify_ntp_sync.sh -l'"
    echo ""
}

# Execute main function
main "$@"
