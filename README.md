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

## Clústeres

```bash
make cluster ENV=dev       # crea el clúster de desarrollo
make cluster ENV=pro       # crea el de producción
make cluster-delete ENV=dev   # lo borra con todo lo que tenga dentro
```

| Entorno | Nodos                  | Puerto en el portátil | Contexto de kubectl |
|---------|------------------------|-----------------------|---------------------|
| dev     | 1 servidor + 1 agente  | 8080                  | `k3d-dev`           |
| pro     | 1 servidor + 2 agentes | 8081                  | `k3d-pro`           |

Cada uno usa un puerto distinto del LoadBalancer, así pueden estar los dos en marcha a la vez.

Namespaces (no se usa `default`):

- `ranking`: la aplicación, PostgreSQL, Redis y MinIO.
- `monitoring`: Prometheus y Grafana.

## Health-check

| Ruta      | Pregunta que responde            | Con la BD caída | Con Redis caído  |
|-----------|----------------------------------|-----------------|------------------|
| `/health` | ¿El proceso está vivo?           | 200             | 200              |
| `/status` | ¿Puede atender a los usuarios?   | 503             | 200 (`degraded`) |

`/health` está pensada para la *liveness probe* y `/status` para la *readiness probe*.

## Tests

```bash
make test
```

Solo necesita Docker. Construye la imagen de tests, arranca un PostgreSQL y un Redis
temporales, ejecuta los tests contra ellos y lo borra todo al terminar.

| Fichero            | Qué comprueba                                                          |
|--------------------|------------------------------------------------------------------------|
| `test_health.py`   | `/health` responde, y con la BD caída `/status` devuelve 503           |
| `test_database.py` | Hay conexión, existen las tablas y la portada lee de la BD             |
| `test_redis.py`    | La segunda lectura sale de Redis y, sin Redis, la app sigue funcionando |

Salida:

```text
tests/test_database.py::test_conexion_a_la_bd PASSED                     [ 11%]
tests/test_database.py::test_existen_las_tablas PASSED                   [ 22%]
tests/test_database.py::test_la_portada_lee_de_la_bd PASSED              [ 33%]
tests/test_health.py::test_health_responde_ok PASSED                     [ 44%]
tests/test_health.py::test_con_la_bd_caida_sigue_viva_pero_no_lista PASSED [ 55%]
tests/test_redis.py::test_redis_responde PASSED                          [ 66%]
tests/test_redis.py::test_la_segunda_lectura_sale_de_redis PASSED        [ 77%]
tests/test_redis.py::test_invalidar_la_cache_obliga_a_volver_a_la_bd PASSED [ 88%]
tests/test_redis.py::test_sin_redis_la_app_sigue_funcionando PASSED      [100%]

============================== 9 passed in 0.12s ===============================
```
