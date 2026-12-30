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

## Desplegar la aplicación

```bash
make hosts             # solo la primera vez: añade los dominios a /etc/hosts
make deploy ENV=dev    # http://app.dev.localhost:8080
make deploy ENV=pro    # http://app.pro.localhost:8081
make status ENV=pro    # qué hay desplegado y en qué nodo
```

`make deploy` sirve para la primera vez y para actualizar: construye la imagen, la mete en
el clúster, crea los Secrets que falten, aplica los manifiestos y espera a que todo arranque.

| Pieza      | Recurso     | dev        | pro        | Por qué ese recurso                              |
|------------|-------------|------------|------------|--------------------------------------------------|
| Web        | Deployment  | 2 réplicas | 4 réplicas | No guarda nada dentro: sus pods son iguales      |
| PostgreSQL | StatefulSet | 1          | 1          | Tiene datos y necesita conservar su disco        |
| MinIO      | StatefulSet | 1          | 1          | Igual: guarda las imágenes que comparten las webs |
| Redis      | Deployment  | no hay     | 1          | Es una caché: si se pierde, se vuelve a llenar   |

Los manifiestos comunes están en `k8s/base`. `k8s/dev` y `k8s/pro` los reutilizan con
Kustomize (viene dentro de `kubectl`) y solo indican lo que cambia.

### Secrets

No hay ninguna contraseña en el repositorio. `scripts/secrets.sh` las genera al azar y las
guarda en Secrets de Kubernetes, distintas en dev y en pro. Si ya existen, no las toca.

### Imagen de MinIO

`minio/minio` se retiró de Docker Hub en septiembre de 2026. Se usa
`cgr.dev/chainguard/minio`: no es la oficial, sino MinIO compilado por Chainguard, y se
descarga sin cuenta.

## Monitorización

```bash
make monitoring ENV=dev         # instala Prometheus y Grafana con Helm
make grafana-password ENV=dev   # contraseña del usuario admin
make traffic ENV=dev            # un minuto de visitas, para ver moverse las gráficas
```

| Entorno | Grafana                             |
|---------|-------------------------------------|
| dev     | <http://grafana.dev.localhost:8080> |
| pro     | <http://grafana.pro.localhost:8081> |

- **Prometheus** recoge cada 15 segundos las métricas de la web (`/metrics`), la CPU y la
  memoria de los pods y el número de réplicas.
- **Grafana** las dibuja en el dashboard *Ranking de videojuegos*, que se abre al entrar.
- Todo está en `k8s/monitoring`: el dashboard y las alertas son archivos del repositorio,
  así que se instalan solos y no hay que configurar nada a mano.

### Alertas

| Alerta                | Se dispara cuando                                                      |
|-----------------------|------------------------------------------------------------------------|
| `WebReplicasNotReady` | Durante 1 minuto hay menos réplicas listas que las pedidas             |
| `WebHighErrorRate`    | Durante 1 minuto más del 5 % de las peticiones acaba en error 5xx      |

Para ver saltar la primera, se apaga la base de datos: las webs dejan de estar listas y en
un par de minutos la alerta aparece en el dashboard y en *Alerting → Alert rules*.

```bash
kubectl --context k3d-dev -n ranking scale statefulset/postgres --replicas=0   # apagar
kubectl --context k3d-dev -n ranking scale statefulset/postgres --replicas=1   # encender
```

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
| `test_metrics.py`  | Las peticiones de usuarios se cuentan en `/metrics` y las probes no    |
| `test_redis.py`    | La segunda lectura sale de Redis y, sin Redis, la app sigue funcionando |

Salida:

```text
tests/test_database.py::test_conexion_a_la_bd PASSED                     [  9%]
tests/test_database.py::test_existen_las_tablas PASSED                   [ 18%]
tests/test_database.py::test_la_portada_lee_de_la_bd PASSED              [ 27%]
tests/test_health.py::test_health_responde_ok PASSED                     [ 36%]
tests/test_health.py::test_con_la_bd_caida_sigue_viva_pero_no_lista PASSED [ 45%]
tests/test_metrics.py::test_las_peticiones_de_usuario_se_cuentan PASSED  [ 54%]
tests/test_metrics.py::test_las_probes_no_se_cuentan PASSED              [ 63%]
tests/test_redis.py::test_redis_responde PASSED                          [ 72%]
tests/test_redis.py::test_la_segunda_lectura_sale_de_redis PASSED        [ 81%]
tests/test_redis.py::test_invalidar_la_cache_obliga_a_volver_a_la_bd PASSED [ 90%]
tests/test_redis.py::test_sin_redis_la_app_sigue_funcionando PASSED      [100%]

============================== 11 passed in 0.19s ==============================
```
