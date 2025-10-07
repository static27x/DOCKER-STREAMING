FROM ubuntu:22.04

# Configurar entorno para modo no interactivo
ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

# Instalar dependencias del sistema y librerías comunes
RUN apt-get update && apt-get install -y \
    ca-certificates \
    tzdata \
    libc6 \
    libssl3 \
    libstdc++6 \
    libgcc-s1 \
    libavcodec58 \
    libavformat58 \
    libavutil56 \
    libswscale5 \
    libswresample3 \
    libavdevice58 \
    libxml2 \
    libcurl4 \
    libjansson4 \
    libmicrohttpd12 \
    libpq5 \
    libsqlite3-0 \
    inotify-tools \
    && ln -fs /usr/share/zoneinfo/$TZ /etc/localtime \
    && dpkg-reconfigure --frontend noninteractive tzdata \
    && rm -rf /var/lib/apt/lists/*

# Crear directorios de trabajo
RUN mkdir -p /app/mediamtx /app/multionvifserver

# Copiar TODOS los archivos de los directorios
COPY media-mtx/ /app/mediamtx/
COPY multionvifserver/ /app/multionvifserver/

# Dar permisos de ejecución
RUN chmod +x /app/mediamtx/mediamtx
RUN chmod +x /app/multionvifserver/start.sh
RUN chmod +x /app/multionvifserver/multionvifserver
RUN find /app/multionvifserver -name "*.sh" -exec chmod +x {} \;

# Exponer puertos comunes
EXPOSE 8554 1935 8888 8899 8000 8001 80 443

# Directorio de trabajo
WORKDIR /app

# Usar CMD en lugar de entrypoint copiado
CMD ["/bin/bash", "/app/entrypoint.sh"]