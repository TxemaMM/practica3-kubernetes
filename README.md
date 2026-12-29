# Práctica 3 · Kubernetes — Ranking de videojuegos

## Requisitos

Hacen falta `git`, `make`, `docker`, `k3d`, `kubectl` y `helm`. Para ver qué falta:

```bash
make check-tools      # si no tienes make: bash scripts/check-tools.sh
```

Instalación en Ubuntu (x86-64) de lo específico de esta práctica:

```bash
# kubectl: el cliente para hablar con Kubernetes
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl && rm kubectl

# k3d: crea clústeres de Kubernetes dentro de Docker
curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash

# helm: instala aplicaciones ya empaquetadas (lo usamos para la monitorización)
curl -fsSL -o get_helm.sh https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-4
bash get_helm.sh && rm get_helm.sh
```
