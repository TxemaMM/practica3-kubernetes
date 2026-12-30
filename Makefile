.DEFAULT_GOAL := help
.PHONY: help check-tools test hosts cluster cluster-delete deploy status

# Entorno sobre el que se trabaja: make cluster ENV=pro
ENV ?= dev
ifeq ($(filter $(ENV),dev pro),)
$(error ENV debe ser dev o pro)
endif

# El contexto va siempre escrito, para no tocar pro creyendo que estamos en dev
KUBECTL := kubectl --context k3d-$(ENV)

HOSTS := app.dev.localhost app.pro.localhost

help: ## Muestra esta ayuda
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  make %-15s %s\n", $$1, $$2}'
	@echo "  Añade ENV=dev o ENV=pro para elegir entorno (por defecto, dev)"

check-tools: ## Comprueba si están instalados docker, k3d, kubectl y helm
	@bash scripts/check-tools.sh

test: ## Ejecuta los tests de la app con un PostgreSQL y un Redis temporales
	@bash scripts/test.sh

hosts: ## Añade los dominios de la práctica a /etc/hosts (pide sudo)
	@for host in $(HOSTS); do \
		grep -qw "$$host" /etc/hosts || echo "127.0.0.1 $$host" | sudo tee -a /etc/hosts; \
	done

cluster: ## Crea el clúster (si no existe) y sus namespaces
	@k3d cluster get $(ENV) >/dev/null 2>&1 || k3d cluster create --config k3d/$(ENV).yaml
	$(KUBECTL) apply -f k8s/base/namespaces.yaml

cluster-delete: ## Borra el clúster y todo lo que tiene dentro
	k3d cluster delete $(ENV)

deploy: ## Despliega o actualiza la aplicación
	@bash scripts/deploy.sh $(ENV)

status: ## Muestra lo que hay desplegado
	$(KUBECTL) --namespace ranking get pods,services,ingress,pvc -o wide
