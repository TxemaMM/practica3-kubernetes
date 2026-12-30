#!/usr/bin/env bash
# Despliega o actualiza la app en un entorno.
set -euo pipefail
cd "$(dirname "$0")/.."

ENV=${1:?Uso: deploy.sh dev|pro}
KUBECTL="kubectl --context k3d-$ENV --namespace ranking"
IMAGE=game-ranking:local
PORT=8080
[ "$ENV" = pro ] && PORT=8081
URL="http://app.$ENV.localhost:$PORT"

echo "==> Construyendo la imagen y metiéndola en el clúster"
docker build --quiet --tag "$IMAGE" app
k3d image import "$IMAGE" --cluster "$ENV"

echo "==> Creando los Secrets que falten"
bash scripts/secrets.sh "$ENV"

# La imagen se llama siempre igual, así que si la web ya estaba desplegada hay que
# reiniciar sus pods (de uno en uno, sin corte) para que cojan la nueva
restart=no
$KUBECTL get deployment web >/dev/null 2>&1 && restart=yes

echo "==> Aplicando los manifiestos de k8s/$ENV"
$KUBECTL apply --server-side -k "k8s/$ENV"
[ "$restart" = yes ] && $KUBECTL rollout restart deployment/web

echo "==> Esperando a que todo esté listo"
wait_all() {
    local resource
    for resource in statefulset/postgres statefulset/minio deployment/web; do
        $KUBECTL rollout status "$resource" --timeout=300s || return 1
    done
    $KUBECTL wait --for=condition=complete job/minio-init --timeout=120s
}
if ! wait_all; then
    echo "ERROR: algo no ha arrancado. Estado de los pods:" >&2
    $KUBECTL get pods >&2
    exit 1
fi

# Que los pods estén en marcha no basta: la portada tiene que abrirse de verdad
echo "==> Comprobando la portada"
if ! curl -fsS --retry 5 --retry-all-errors --output /dev/null "$URL"; then
    echo "ERROR: la portada no responde bien. Último error de la web:" >&2
    $KUBECTL logs --selector app=web --tail=200 | grep Error | tail -n 3 >&2 || true
    exit 1
fi
echo "Listo: $URL"
