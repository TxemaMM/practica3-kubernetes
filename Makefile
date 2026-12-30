.DEFAULT_GOAL := help
.PHONY: help check-tools test cluster cluster-delete

# Entorno sobre el que se trabaja: make cluster ENV=pro
ENV ?= dev
ifeq ($(filter $(ENV),dev pro),)
$(error ENV debe ser dev o pro)
endif

# El contexto va siempre escrito, para no tocar pro creyendo que estamos en dev
KUBECTL := kubectl --context k3d-$(ENV)

help: ## Muestra esta ayuda
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  make %-15s %s\n", $$1, $$2}'
	@echo "  Añade ENV=dev o ENV=pro para elegir entorno (por defecto, dev)"

check-tools: ## Comprueba si están instalados docker, k3d, kubectl y helm
	@bash scripts/check-tools.sh

test: ## Ejecuta los tests de la app con un PostgreSQL y un Redis temporales
	@bash scripts/test.sh

cluster: ## Crea el clúster (si no existe) y sus namespaces
	@k3d cluster get $(ENV) >/dev/null 2>&1 || k3d cluster create --config k3d/$(ENV).yaml
	$(KUBECTL) apply -f k8s/base/namespaces.yaml

cluster-delete: ## Borra el clúster y todo lo que tiene dentro
	k3d cluster delete $(ENV)
