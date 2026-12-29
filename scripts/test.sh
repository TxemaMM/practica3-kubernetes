#!/usr/bin/env bash
# Ejecuta los tests de la app contra un PostgreSQL y un Redis de usar y tirar.
# Solo hace falta Docker. Al terminar se borra todo, también si algo falla.
set -euo pipefail
cd "$(dirname "$0")/.."

NAME=ranking-test
IMAGE=game-ranking:test

cleanup() {
    docker rm -fv "$NAME-db" "$NAME-cache" >/dev/null 2>&1 || true
    docker network rm "$NAME" >/dev/null 2>&1 || true
}
trap cleanup EXIT
cleanup   # por si quedó algo de una ejecución anterior

# Contraseñas aleatorias en cada ejecución: no hay ninguna escrita en el repo
POSTGRES_PASSWORD=$(openssl rand -hex 16)
SECRET_KEY=$(openssl rand -hex 16)
export POSTGRES_PASSWORD SECRET_KEY

echo "==> Construyendo la imagen de tests"
docker build --quiet --target test --tag "$IMAGE" app

echo "==> Arrancando PostgreSQL y Redis"
docker network create "$NAME" >/dev/null
docker run -d --name "$NAME-db" --network "$NAME" \
    -e POSTGRES_DB=ranking -e POSTGRES_USER=ranking -e POSTGRES_PASSWORD \
    -v "$PWD/db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro" \
    postgres:16-alpine >/dev/null
docker run -d --name "$NAME-cache" --network "$NAME" redis:7-alpine >/dev/null

# Por TCP (-h): mientras se ejecuta init.sql, PostgreSQL solo escucha en local
db_ready() {
    docker exec "$NAME-db" pg_isready -q -h "$NAME-db" -U ranking 2>/dev/null
}
for _ in $(seq 30); do
    db_ready && break
    sleep 1
done
if ! db_ready; then
    echo "ERROR: PostgreSQL no ha arrancado. Últimas líneas de su log:" >&2
    docker logs --tail 20 "$NAME-db" >&2
    exit 1
fi

echo "==> Ejecutando los tests"
docker run --rm --network "$NAME" \
    -e DB_HOST="$NAME-db" -e POSTGRES_DB=ranking -e POSTGRES_USER=ranking \
    -e POSTGRES_PASSWORD -e SECRET_KEY \
    -e CACHE_ENABLED=true -e REDIS_HOST="$NAME-cache" \
    "$IMAGE"
