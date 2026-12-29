#!/usr/bin/env bash
# Comprueba qué herramientas de la práctica están instaladas. No instala nada.
set -u

missing=0

# Uso: check <programa> <guía de instalación> <comando que muestra la versión>
check() {
    local name=$1 url=$2
    shift 2
    if command -v "$name" >/dev/null 2>&1; then
        printf '  OK     %-8s %s\n' "$name" "$("$@" 2>/dev/null | head -n 1)"
    else
        printf '  FALTA  %-8s %s\n' "$name" "$url"
        missing=1
    fi
}

echo "Herramientas:"
check git     https://git-scm.com/downloads/linux              git --version
check make    "sudo apt install make"                          make --version
check docker  https://docs.docker.com/engine/install/ubuntu/   docker --version
check k3d     https://k3d.io/stable/#installation              k3d version
check kubectl https://kubernetes.io/docs/tasks/tools/          kubectl version --client
check helm    https://helm.sh/docs/intro/install/              helm version --short

# Tener el programa 'docker' no basta: el servicio también debe responder
if command -v docker >/dev/null 2>&1 && ! docker info >/dev/null 2>&1; then
    echo "  AVISO  docker está instalado pero no responde:"
    echo "         ¿está arrancado el servicio? ¿estás en el grupo 'docker'?"
    missing=1
fi

if [ "$missing" -eq 0 ]; then
    echo "Todo listo."
else
    echo "Instala o arregla lo que falta y vuelve a ejecutar el script."
fi
exit "$missing"
