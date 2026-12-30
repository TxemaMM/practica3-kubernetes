#!/usr/bin/env bash
# Instala o actualiza Prometheus y Grafana en un entorno, con nuestro dashboard y alertas.
set -euo pipefail
cd "$(dirname "$0")/.."

ENV=${1:?Uso: monitoring.sh dev|pro}
KUBECTL="kubectl --context k3d-$ENV --namespace monitoring"
CHART_VERSION=96.13.1
PORT=8080
[ "$ENV" = pro ] && PORT=8081

echo "==> Contraseña de Grafana"
if $KUBECTL get secret grafana >/dev/null 2>&1; then
    echo "secret/grafana ya existe, no se toca"
else
    printf 'admin-user=admin\nadmin-password=%s\n' "$(openssl rand -hex 12)" |
        $KUBECTL create secret generic grafana --from-env-file=/dev/stdin
fi

echo "==> Instalando Prometheus y Grafana con Helm (la primera vez tarda unos minutos)"
helm upgrade --install monitoring kube-prometheus-stack \
    --repo https://prometheus-community.github.io/helm-charts \
    --version "$CHART_VERSION" \
    --kube-context "k3d-$ENV" \
    --namespace monitoring \
    --values k8s/monitoring/values.yaml \
    --set "grafana.ingress.hosts={grafana.$ENV.localhost}" \
    --wait --timeout 10m >/dev/null

echo "==> Aplicando nuestro dashboard y nuestras alertas"
$KUBECTL apply --server-side -k k8s/monitoring

echo "Listo: http://grafana.$ENV.localhost:$PORT (usuario: admin)"
echo "Contraseña: make grafana-password ENV=$ENV"
