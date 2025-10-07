#!/bin/bash

# Función para reiniciar MultiONVIF
restart_multionvif() {
    echo "$(date): Reiniciando MultiONVIF..."
    pkill multionvifserver
    sleep 2
    cd /app/multionvifserver
    rm -f onvifrun.cfg  # Forzar nueva configuración
    
    if [ -f ./start.sh ]; then
        ./start.sh &
    else
        ./multionvifserver &
    fi
    echo "$(date): MultiONVIF reiniciado"
}

# Función para reiniciar MediaMTX
restart_mediamtx() {
    echo "$(date): Reiniciando MediaMTX..."
    pkill mediamtx
    sleep 2
    cd /app/mediamtx
    ./mediamtx &
    echo "$(date): MediaMTX reiniciado"
}

# Monitorear cambios en configuraciones
monitor_config_changes() {
    echo "$(date): Iniciando monitoreo de cambios en configuraciones..."
    while true; do
        # Monitorear onvif.cfg
        if [ -n "$(find /app/multionvifserver/onvif.cfg -mmin -1 2>/dev/null)" ]; then
            echo "$(date): Cambio detectado en onvif.cfg"
            restart_multionvif
        fi
        
        # Monitorear mediamtx.yml
        if [ -n "$(find /app/mediamtx/mediamtx.yml -mmin -1 2>/dev/null)" ]; then
            echo "$(date): Cambio detectado en mediamtx.yml"
            restart_mediamtx
        fi
        
        sleep 30
    done
}

# Iniciar servicios por primera vez
echo "$(date): Iniciando servicios..."

# Iniciar MediaMTX
echo "$(date): Iniciando MediaMTX..."
cd /app/mediamtx
./mediamtx &

# Iniciar MultiONVIF
echo "$(date): Iniciando MultiONVIF Server..."
cd /app/multionvifserver
rm -f onvifrun.cfg  # Eliminar configuración anterior

if [ -f ./start.sh ]; then
    ./start.sh &
else
    ./multionvifserver &
fi

# Iniciar monitoreo en segundo plano
monitor_config_changes &

echo "$(date): Todos los servicios iniciados"
echo "$(date): MediaMTX - http://localhost:8888/"
echo "$(date): MultiONVIF - Puerto 8899"
echo "$(date): Monitoreando cambios en configuraciones..."

# Mantener el contenedor activo
wait