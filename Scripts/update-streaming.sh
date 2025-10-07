#!/bin/bash
echo "🔄 Actualizando servicios..."
docker-compose down
docker-compose up -d --build
echo "✅ Servicios actualizados"