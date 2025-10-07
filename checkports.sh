#!/bin/bash

# Script para verificar puertos basado en los archivos de configuración
# Extrae los puertos de mediamtx.yml y onvif.cfg

echo "=== VERIFICACIÓN DE PUERTOS BASADA EN CONFIGURACIÓN ==="
echo

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Función para extraer puertos de mediamtx.yml
extract_mediamtx_ports() {
    local config_file="$1"
    local ports=()
    
    if [ -f "$config_file" ]; then
        echo "📋 Extrayendo puertos de MediaMTX..."
        
        # Extraer puertos usando grep y awk
        while IFS= read -r line; do
            if [[ $line =~ :([0-9]+) ]]; then
                port="${BASH_REMATCH[1]}"
                # Solo agregar si no está duplicado
                if [[ ! " ${ports[@]} " =~ " ${port} " ]]; then
                    ports+=("$port")
                fi
            fi
        done < <(grep -E "Address: :[0-9]+|rtspAddress: :[0-9]+|rtmpAddress: :[0-9]+|hlsAddress: :[0-9]+|webrtcAddress: :[0-9]+|apiAddress: :[0-9]+|metricsAddress: :[0-9]+" "$config_file")
    else
        echo "⚠️  Archivo $config_file no encontrado"
    fi
    
    echo "${ports[@]}"
}

# Función para extraer puertos de onvif.cfg (XML)
extract_onvif_ports() {
    local config_file="$1"
    local ports=()
    
    if [ -f "$config_file" ]; then
        echo "📋 Extrayendo puertos de MultiONVIF..."
        
        # Extraer puertos del XML
        while IFS= read -r line; do
            if [[ $line =~ \<http_port\>([0-9]+)\<\/http_port\> ]]; then
                port="${BASH_REMATCH[1]}"
                ports+=("$port")
            elif [[ $line =~ \<https_port\>([0--9]+)\<\/https_port\> ]]; then
                port="${BASH_REMATCH[1]}"
                ports+=("$port")
            fi
        done < "$config_file"
    else
        echo "⚠️  Archivo $config_file no encontrado"
    fi
    
    echo "${ports[@]}"
}

# Función para verificar puerto
check_port() {
    local port=$1
    if command -v ss >/dev/null 2>&1; then
        if ss -tulpn 2>/dev/null | grep -q ":${port} "; then
            return 1 # Puerto en uso
        fi
    elif command -v netstat >/dev/null 2>&1; then
        if netstat -tulpn 2>/dev/null | grep -q ":${port} "; then
            return 1 # Puerto en uso
        fi
    fi
    return 0 # Puerto libre
}

# Función para obtener proceso usando el puerto
get_process_using_port() {
    local port=$1
    if command -v lsof >/dev/null 2>&1; then
        lsof -i :${port} 2>/dev/null | awk 'NR==2 {print $1}'
    elif command -v ss >/dev/null 2>&1; then
        ss -tulpn | grep ":${port} " | awk '{print $7}' | cut -d':' -f2
    else
        echo "desconocido"
    fi
}

# Archivos de configuración
MEDIAMTX_CONFIG="./media-mtx/mediamtx.yml"
ONVIF_CONFIG="./multionvifserver/onvif.cfg"

# Extraer puertos de configuración
echo "🔍 Analizando archivos de configuración..."
MEDIAMTX_PORTS=($(extract_mediamtx_ports "$MEDIAMTX_CONFIG"))
ONVIF_PORTS=($(extract_onvif_ports "$ONVIF_CONFIG"))

# Combinar todos los puertos y eliminar duplicados
ALL_PORTS=($(echo "${MEDIAMTX_PORTS[@]} ${ONVIF_PORTS[@]}" | tr ' ' '\n' | sort -un | tr '\n' ' '))

echo
echo "📊 Puertos detectados en configuración:"
echo "   MediaMTX: ${MEDIAMTX_PORTS[*]}"
echo "   MultiONVIF: ${ONVIF_PORTS[*]}"
echo "   Total únicos: ${ALL_PORTS[*]}"
echo "----------------------------------------"

# Verificar cada puerto
all_ports_free=true
conflicting_ports=()

for port in "${ALL_PORTS[@]}"; do
    if [ -n "$port" ]; then
        if check_port $port; then
            echo -e "${GREEN}✅ Puerto ${port} - LIBRE${NC}"
        else
            echo -e "${RED}❌ Puerto ${port} - EN USO${NC}"
            process=$(get_process_using_port $port)
            echo -e "   Proceso: ${YELLOW}${process}${NC}"
            all_ports_free=false
            conflicting_ports+=($port)
        fi
    fi
done

echo "----------------------------------------"

# Mostrar resumen
if $all_ports_free; then
    echo -e "${GREEN}🎉 Todos los puertos de configuración están disponibles!${NC}"
    echo "Puedes ejecutar el contenedor sin problemas."
else
    echo -e "${YELLOW}⚠️  Puertos en conflicto: ${conflicting_ports[*]}${NC}"
    echo
    echo -e "${YELLOW}Posibles soluciones:${NC}"
    echo "1. Detener los procesos que usan esos puertos"
    echo "2. Cambiar los puertos en la configuración"
    echo "3. Usar --network host (recomendado)"
fi

# Mostrar información de configuración actual
echo
echo -e "${YELLOW}📝 Resumen de configuración actual:${NC}"
echo "MediaMTX:"
for port in "${MEDIAMTX_PORTS[@]}"; do
    service=""
    case $port in
        9554) service="RTSP" ;;
        9935) service="RTMP" ;;
        10888) service="HLS" ;;
        10889) service="WebRTC" ;;
        3232) service="API" ;;
        3233) service="Metrics" ;;
    esac
    echo "  Puerto $port: $service"
done

echo "MultiONVIF:"
for port in "${ONVIF_PORTS[@]}"; do
    echo "  Puerto $port: HTTP/HTTPS ONVIF"
done