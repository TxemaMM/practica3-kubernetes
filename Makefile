.DEFAULT_GOAL := help
.PHONY: help check-tools

help: ## Muestra esta ayuda
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  make %-14s %s\n", $$1, $$2}'

check-tools: ## Comprueba si están instalados docker, k3d, kubectl y helm
	@bash scripts/check-tools.sh
