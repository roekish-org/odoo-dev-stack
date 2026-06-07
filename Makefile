# Odoo dev stack — convenience wrapper around docker compose.
# Run `make` or `make help` to see all targets.

# Database used by init-db / shell / psql. Override: `make init-db DB=acme`
DB ?= odoo
# Throwaway database name used by `verify`.
VERIFY_DB ?= verify_l10n_fr

# Resolve POSTGRES_USER from .env (fallback to odoo) for psql/dropdb helpers.
PGUSER := $(shell grep -E '^POSTGRES_USER=' .env 2>/dev/null | cut -d= -f2)
PGUSER := $(if $(PGUSER),$(PGUSER),odoo)

COMPOSE := docker compose

# Linter. Override if ruff isn't on PATH, e.g. `make lint RUFF="uvx ruff"`.
RUFF ?= ruff

.DEFAULT_GOAL := help

.PHONY: help env up down restart destroy logs ps pull init-db verify \
        shell odoo-shell psql lint lint-fix ci-smoke

help: ## Show this help
	@echo "Odoo dev stack — available targets:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

env: ## Create .env from .env.example if it does not exist
	@test -f .env || (cp .env.example .env && echo "Created .env from .env.example")

up: env ## Start the stack in the background
	$(COMPOSE) up -d
	@echo ""
	@echo "Odoo is starting. Open http://localhost:$$(grep -E '^ODOO_PORT=' .env | cut -d= -f2) in a few seconds."
	@echo "First run? Create a database at /web/database/manager (master password: see config/odoo.conf)."

down: ## Stop the stack (keeps data volumes)
	$(COMPOSE) down

restart: ## Restart the Odoo service only
	$(COMPOSE) restart odoo

destroy: ## Stop and DELETE all data (db + filestore volumes)
	$(COMPOSE) down -v

logs: ## Follow Odoo logs
	$(COMPOSE) logs -f odoo

ps: ## Show stack status
	$(COMPOSE) ps

pull: ## Pull pinned images (odoo:18.0, postgres:16)
	$(COMPOSE) pull

init-db: env ## Create dev DB $(DB) with French localization (base + l10n_fr, fr_FR)
	$(COMPOSE) run --rm odoo odoo -d $(DB) -i base,l10n_fr \
		--load-language=fr_FR --without-demo=False --stop-after-init
	@echo "Database '$(DB)' ready with l10n_fr. Start the stack (make up) and log in."

verify: env ## Verify l10n_fr installs cleanly into a throwaway DB, then drop it
	@echo ">> Installing l10n_fr into throwaway DB '$(VERIFY_DB)'..."
	$(COMPOSE) run --rm odoo odoo -d $(VERIFY_DB) -i l10n_fr \
		--load-language=fr_FR --without-demo=all --stop-after-init
	@echo ">> Dropping throwaway DB '$(VERIFY_DB)'..."
	-$(COMPOSE) exec -T db dropdb -U $(PGUSER) --if-exists $(VERIFY_DB)
	@echo ">> OK: l10n_fr installed and verified."

shell: ## Open a bash shell in the running Odoo container
	$(COMPOSE) exec odoo bash

odoo-shell: ## Open an interactive Odoo (Python) shell on DB $(DB)
	$(COMPOSE) exec odoo odoo shell -d $(DB)

psql: ## Open psql against DB $(DB)
	$(COMPOSE) exec db psql -U $(PGUSER) -d $(DB)

lint: ## Lint addons + scripts (ruff check + format check)
	$(RUFF) check addons scripts
	$(RUFF) format --check addons scripts

lint-fix: ## Auto-fix lint + format issues
	$(RUFF) check --fix addons scripts
	$(RUFF) format addons scripts

ci-smoke: ## Install + test every custom addon against the Docker stack (what CI runs)
	bash scripts/ci_smoke.sh
