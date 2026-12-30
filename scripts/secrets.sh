#!/usr/bin/env bash
# Crea los Secrets del entorno con contraseñas aleatorias. No se guardan en ningún
# archivo: solo existen dentro del clúster. Si un Secret ya existe, no lo toca.
set -euo pipefail

ENV=${1:?Uso: secrets.sh dev|pro}
KUBECTL="kubectl --context k3d-$ENV --namespace ranking"

random() { openssl rand -hex 16; }

# Uso: create <nombre> CLAVE=valor...
create() {
    local name=$1
    shift
    if $KUBECTL get secret "$name" >/dev/null 2>&1; then
        echo "secret/$name ya existe, no se toca"
    else
        # Por la entrada estándar: así no salen en la lista de procesos
        printf '%s\n' "$@" | $KUBECTL create secret generic "$name" --from-env-file=/dev/stdin
    fi
}

create postgres "POSTGRES_DB=ranking" "POSTGRES_USER=ranking" "POSTGRES_PASSWORD=$(random)"
create minio    "MINIO_ROOT_USER=ranking" "MINIO_ROOT_PASSWORD=$(random)"
create web      "SECRET_KEY=$(random)"
if [ "$ENV" = pro ]; then
    create redis "REDIS_PASSWORD=$(random)"
fi
