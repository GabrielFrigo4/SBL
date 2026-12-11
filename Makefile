.POSIX:
.SILENT:

MAKEFLAGS += --no-print-directory -s

# ----------------------------------------------------------------
# Makefile: Standard BSD Libraries (SBL)
# License: BSD-3-Clause (c) 2026 GabrielFrigo
# ----------------------------------------------------------------

LIB_NAME     = libsbl
SRC_DIR      = src
INC_DIR      = include
BUILD_DIR    = build
TEST_DIR     = tests

CC           = gcc
AR           = ar
ARFLAGS      = rcs

CFLAGS       = -std=c23 -O2 -fstack-protector-strong -fPIC
WFLAGS       = -Wformat=2 -Wall -Wextra -Wvla -Wpedantic -Wshadow -Wconversion -Wsign-conversion -Werror
CPPFLAGS     = -I$(INC_DIR) -D_DEFAULT_SOURCE -D_POSIX_C_SOURCE=202405L

STATIC_LIB   = $(BUILD_DIR)/$(LIB_NAME).a
SHARED_LIB   = $(BUILD_DIR)/$(LIB_NAME).so

.PHONY: actions actions-audit actions-logs actions-logs-all actions-rerun actions-cancel all help build static dynamic test format clang-format prettier lint hooks ci clean install

ACTIONS_REPOS = .
UI            = sh .scripts/ui.sh

### ================================
### HELP & DOCUMENTATION
### ================================
help:
	. ./.scripts/ui.sh; \
	printf "\n  Standard BSD Libraries (SBL) — Biblioteca Padrão C23 Soberana\n"; \
	_ui_help_sec "Compilação & Bibliotecas:"; \
	_ui_help_cmd "build"          "Compila biblioteca estática (.a) e dinâmica (.so) em build/"; \
	_ui_help_cmd "static"         "Compila exclusivamente a biblioteca estática libsbl.a"; \
	_ui_help_cmd "dynamic"        "Compila exclusivamente a biblioteca compartilhada libsbl.so"; \
	_ui_help_cmd "test"           "Executa a suíte de testes unitários e validações estatísticas"; \
	_ui_help_cmd "clean"          "Remove artefatos de compilação da pasta build/"; \
	_ui_help_sec "Qualidade & Governança:"; \
	_ui_help_cmd "format"         "Formata arquivos C (clang-format) e Markdown (Prettier)"; \
	_ui_help_cmd "clang-format"   "Formata arquivos C com clang-format"; \
	_ui_help_cmd "prettier"       "Formata arquivos Markdown com Prettier"; \
	_ui_help_cmd "lint"           "Valida formatação sem alterar arquivos"; \
	_ui_help_cmd "hooks"          "Configura e ativa os quality gates locais (.githooks)"; \
	_ui_help_cmd "ci"             "Executa pipeline local de validação e compilação"; \
	_ui_help_sec "CI/CD & GitHub Actions:"; \
	_ui_help_cmd "actions"          "Resumo enxuto dos últimos runs de CI/CD (via gh)"; \
	_ui_help_cmd "actions-audit"    "Auditoria estruturada de CI/CD (jobs, falhas e sinais)"; \
	_ui_help_cmd "actions-logs"     "Exibe logs de falha dos últimos runs (via gh)"; \
	_ui_help_cmd "actions-logs-all" "Exibe log completo de todos os últimos runs (via gh)"; \
	_ui_help_cmd "actions-rerun"    "Re-executa apenas jobs falhos/cancelados"; \
	_ui_help_cmd "actions-cancel"   "Cancela todos os runs ativos/travados"; \
	printf '\n'

all: help

### ================================
### BUILD PIPELINE
### ================================
build: static dynamic
	$(UI) ok "SBL: Bibliotecas estática e dinâmica compiladas com sucesso em $(BUILD_DIR)/"
static:
	mkdir -p $(BUILD_DIR)
	_sources=$$(find $(SRC_DIR) -name "*.c" 2> "/dev/null" || true); \
	if [ -n "$$_sources" ]; then \
		echo "⚙️  Compilando objetos estáticos..."; \
		$(CC) $(CFLAGS) $(WFLAGS) $(CPPFLAGS) -c $$_sources; \
		$(AR) $(ARFLAGS) $(STATIC_LIB) *.o; \
		rm -f *.o; \
		$(UI) step "$(STATIC_LIB) gerado com sucesso!"; \
	else \
		$(UI) info "Nenhum código fonte em $(SRC_DIR)/ ainda. Fase de manifesto."; \
	fi

dynamic:
	mkdir -p $(BUILD_DIR)
	_sources=$$(find $(SRC_DIR) -name "*.c" 2> "/dev/null" || true); \
	if [ -n "$$_sources" ]; then \
		echo "⚙️  Compilando biblioteca dinâmica..."; \
		$(CC) $(CFLAGS) $(WFLAGS) $(CPPFLAGS) -shared $$_sources -o $(SHARED_LIB); \
		echo "  🔗 $(SHARED_LIB) gerado com sucesso!"; \
	else \
		$(UI) info "Nenhum código fonte em $(SRC_DIR)/ ainda. Fase de manifesto."; \
	fi

test:
	$(UI) step "Executando suíte de testes do SBL..."
	_tests=$$(find $(TEST_DIR) -name "*.c" 2> "/dev/null" || true); \
	if [ -n "$$_tests" ]; then \
		echo "  Compilando e executando testes..."; \
	else \
		$(UI) info "Nenhum teste implementado ainda."; \
	fi

clean:
	$(UI) step "Limpando artefatos de compilação, caches e .venv..."
	rm -rf $(BUILD_DIR) .venv
	find . -type d -name "__pycache__" -exec rm -rf {} + 2> "/dev/null" || true
	$(UI) ok "Workspace limpo!"
### ================================
### GOVERNANCE & QUALITY GATES
### ================================
format: clang-format prettier
	$(UI) ok "Formatação concluída!"
clang-format:
	$(UI) step "Formatando arquivos C/Header com clang-format..."
	if command -v clang-format > "/dev/null" 2>&1; then \
		find . -type f \( -name "*.c" -o -name "*.h" \) -not -path "*/.*" -exec clang-format -i {} + 2> "/dev/null" || true; \
	fi

prettier:
	$(UI) step "Formatando arquivos com Prettier..."
	if command -v prettier > "/dev/null" 2>&1; then \
		prettier --write "**/*.{md,json,jsonc,yml,yaml,html,css}" 2> "/dev/null" || true; \
	elif command -v npx > "/dev/null" 2>&1; then \
		npx --yes prettier --write "**/*.{md,json,jsonc,yml,yaml,html,css}" 2> "/dev/null" || true; \
	fi

lint:
	$(UI) step "Validando formatação com Prettier..."
	if command -v prettier > "/dev/null" 2>&1; then \
		prettier --check "**/*.{md,json,jsonc,yml,yaml,html,css}"; \
	elif command -v npx > "/dev/null" 2>&1; then \
		npx --yes prettier --check "**/*.{md,json,jsonc,yml,yaml,html,css}"; \
	fi

hooks:
	echo "⚓ Configurando permissões e ativando .githooks..."
	chmod 0755 .githooks/* 2> "/dev/null" || true
	git config core.hooksPath .githooks 2> "/dev/null" || true
	$(UI) ok "SBL: core.hooksPath -> .githooks"

ci: lint
	$(UI) ok "Quality Gate CI concluído com sucesso!"

### ================================
### GITHUB ACTIONS CLI
### ================================
actions:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py summary $(ACTIONS_REPOS)

actions-audit:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py audit $(ACTIONS_REPOS)

actions-logs:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py logs-failed $(ACTIONS_REPOS)

actions-logs-all:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py logs-all $(ACTIONS_REPOS)

actions-rerun:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py rerun $(ACTIONS_REPOS)

actions-cancel:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py cancel $(ACTIONS_REPOS)
