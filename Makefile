.PHONY: help up down restart logs status dev-proxy stop-proxy proxy-status check-ports clean-certs setup-https install-mkcert cert cert-wildcard list-certs

# Цвета для вывода
BLUE := \033[0;34m
GREEN := \033[0;32m
YELLOW := \033[0;33m
NC := \033[0m # No Color

help: ## Показать это сообщение помощи
	@echo "$(BLUE)Level80 ID - Доступные команды:$(NC)"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-20s$(NC) %s\n", $$1, $$2}'

# ============================================
# Docker (рекомендуется)
# ============================================

up: ## Запустить Caddy в Docker
	@echo "$(YELLOW)Запуск Caddy в Docker...$(NC)"
	@if [ ! -d certs ] || [ -z "$$(ls -A certs/*.pem 2>/dev/null)" ]; then \
		echo "$(YELLOW)❌ Не найдено ни одного сертификата!$(NC)"; \
		echo "$(BLUE)Создайте сертификат:$(NC)"; \
		echo "  $(GREEN)make setup-https$(NC)                    # для id.level80.test"; \
		echo "  $(GREEN)make cert DOMAIN=example.test$(NC)       # для конкретного домена"; \
		echo "  $(GREEN)make cert-wildcard DOMAIN=test$(NC)      # wildcard *.test"; \
		exit 1; \
	fi
	@docker compose up -d
	@echo "$(GREEN)✓ Caddy запущен в Docker$(NC)"
	@echo "$(BLUE)Логи: $(GREEN)make logs$(NC)"
	@echo "$(BLUE)Остановить: $(GREEN)make down$(NC)"

down: ## Остановить Caddy в Docker
	@echo "$(YELLOW)Остановка Caddy...$(NC)"
	@docker compose down
	@echo "$(GREEN)✓ Caddy остановлен$(NC)"

restart: ## Перезапустить Caddy в Docker
	@echo "$(YELLOW)Перезапуск Caddy...$(NC)"
	@docker compose restart
	@echo "$(GREEN)✓ Caddy перезапущен$(NC)"

logs: ## Показать логи Caddy
	@docker compose logs -f caddy

status: ## Показать статус контейнера
	@docker compose ps

# ============================================
# Локальная разработка (БЕЗ Docker)
# ============================================

dev-proxy: ## Запустить Caddy reverse proxy на :443 (локально)
	@echo "$(YELLOW)Запуск Caddy reverse proxy...$(NC)"
	@if [ ! -d certs ] || [ -z "$$(ls -A certs/*.pem 2>/dev/null)" ]; then \
		echo "$(YELLOW)❌ Не найдено ни одного сертификата!$(NC)"; \
		echo "$(BLUE)Создайте сертификат:$(NC)"; \
		echo "  $(GREEN)make setup-https$(NC)                    # для id.level80.test"; \
		echo "  $(GREEN)make cert DOMAIN=example.test$(NC)       # для конкретного домена"; \
		echo "  $(GREEN)make cert-wildcard DOMAIN=test$(NC)      # wildcard *.test"; \
		exit 1; \
	fi
	@if ! command -v caddy &> /dev/null; then \
		echo "$(YELLOW)Установка Caddy...$(NC)"; \
		brew install caddy; \
	fi
	@if sudo lsof -Pi :443 -sTCP:LISTEN -t >/dev/null 2>&1; then \
		echo "$(YELLOW)⚠️  Порт 443 уже занят:$(NC)"; \
		sudo lsof -Pi :443 -sTCP:LISTEN; \
		exit 1; \
	fi
	@echo "$(GREEN)✓ Caddy запущен$(NC)"
	@echo "$(YELLOW)Для остановки: Ctrl+C$(NC)"
	@sudo caddy run --config Caddyfile

stop-proxy: ## Остановить Caddy proxy
	@echo "$(YELLOW)Остановка Caddy proxy...$(NC)"
	@pkill -f "caddy run" || echo "$(YELLOW)Caddy не запущен$(NC)"
	@echo "$(GREEN)✓ Caddy остановлен$(NC)"

proxy-status: ## Проверить статус Caddy и занятые порты
	@echo "$(BLUE)Статус Caddy:$(NC)"
	@pgrep -fl "caddy run" || echo "$(YELLOW)Caddy не запущен$(NC)"
	@echo ""
	@echo "$(BLUE)Порт 443:$(NC)"
	@sudo lsof -Pi :443 -sTCP:LISTEN || echo "$(GREEN)Порт 443 свободен$(NC)"

check-ports: ## Проверить какие порты используются
	@echo "$(BLUE)Используемые порты:$(NC)"
	@echo "$(YELLOW)Порт 3000 (server):$(NC)"
	@lsof -Pi :3000 -sTCP:LISTEN || echo "  $(GREEN)Свободен$(NC)"
	@echo "$(YELLOW)Порт 5173 (client):$(NC)"
	@lsof -Pi :5173 -sTCP:LISTEN || echo "  $(GREEN)Свободен$(NC)"
	@echo "$(YELLOW)Порт 443 (proxy):$(NC)"
	@sudo lsof -Pi :443 -sTCP:LISTEN || echo "  $(GREEN)Свободен$(NC)"

# ============================================
# Очистка
# ============================================

clean-certs: ## Удалить SSL сертификаты
	@echo "$(YELLOW)Удаление SSL сертификатов...$(NC)"
	rm -rf certs
	@echo "$(GREEN)✓ Сертификаты удалены$(NC)"

# ============================================
# Утилиты
# ============================================

setup-https: ## Настроить HTTPS для локальной разработки (id.level80.test)
	@$(MAKE) install-mkcert
	@$(MAKE) cert DOMAIN=id.level80.test
	@echo ""
	@echo "$(GREEN)✓ HTTPS настроен успешно!$(NC)"
	@echo ""
	@echo "$(BLUE)Теперь можете запустить dev окружение:$(NC)"
	@echo "  $(GREEN)make dev$(NC)  # Запустить всё одной командой"
	@echo ""
	@echo "$(YELLOW)Или в отдельных терминалах:$(NC)"
	@echo "  $(GREEN)make dev-proxy$(NC)   # Terminal 1"
	@echo "  $(GREEN)make dev-server$(NC)  # Terminal 2"
	@echo "  $(GREEN)make dev-client$(NC)  # Terminal 3"
	@echo ""
	@echo "$(BLUE)Откройте: $(GREEN)https://id.level80.test$(NC)"

install-mkcert: ## Установить mkcert и инициализировать CA
	@if ! command -v mkcert &> /dev/null; then \
		echo "$(YELLOW)Установка mkcert...$(NC)"; \
		brew install mkcert nss; \
	fi
	@echo "$(YELLOW)Установка локального CA...$(NC)"
	@mkcert -install

cert: ## Создать сертификат для домена (использование: make cert DOMAIN=example.test)
ifndef DOMAIN
	@echo "$(YELLOW)❌ Укажите домен: make cert DOMAIN=example.test$(NC)"
	@exit 1
endif
	@echo "$(YELLOW)Создание сертификата для $(DOMAIN)...$(NC)"
	@mkdir -p certs
	@cd certs && mkcert $(DOMAIN)
	@echo "$(YELLOW)Добавление домена в /etc/hosts...$(NC)"
	@grep -q "$(DOMAIN)" /etc/hosts || echo "127.0.0.1 $(DOMAIN)" | sudo tee -a /etc/hosts
	@echo "$(GREEN)✓ Сертификат для $(DOMAIN) создан!$(NC)"
	@echo "$(BLUE)Файлы:$(NC)"
	@echo "  certs/$(DOMAIN).pem"
	@echo "  certs/$(DOMAIN)-key.pem"

cert-wildcard: ## Создать wildcard сертификат (использование: make cert-wildcard DOMAIN=test)
ifndef DOMAIN
	@echo "$(YELLOW)❌ Укажите базовый домен: make cert-wildcard DOMAIN=test$(NC)"
	@exit 1
endif
	@echo "$(YELLOW)Создание wildcard сертификата для *.$(DOMAIN)...$(NC)"
	@mkdir -p certs
	@cd certs && mkcert "*.$(DOMAIN)" $(DOMAIN)
	@echo "$(GREEN)✓ Wildcard сертификат для *.$(DOMAIN) создан!$(NC)"
	@echo "$(BLUE)Файлы:$(NC)"
	@echo "  certs/_wildcard.$(DOMAIN).pem"
	@echo "  certs/_wildcard.$(DOMAIN)-key.pem"
	@echo ""
	@echo "$(YELLOW)⚠️  Wildcard сертификат *.$(DOMAIN) покрывает только:$(NC)"
	@echo "  ✓ mocourses.$(DOMAIN)"
	@echo "  ✓ mojournal.$(DOMAIN)"
	@echo "  ✗ id.level80.$(DOMAIN) (поддомен 2-го уровня - нужен отдельный cert)"

list-certs: ## Показать все созданные сертификаты
	@echo "$(BLUE)Созданные сертификаты:$(NC)"
	@if [ -d certs ]; then \
		ls -lh certs/*.pem 2>/dev/null | awk '{print "  " $$9}' || echo "  $(YELLOW)Нет сертификатов$(NC)"; \
	else \
		echo "  $(YELLOW)Директория certs не существует$(NC)"; \
	fi
	@echo ""
	@echo "$(BLUE)Домены в /etc/hosts:$(NC)"
	@grep -E "127\.0\.0\.1.*\.test|127\.0\.0\.1.*\.ru" /etc/hosts 2>/dev/null | sed 's/^/  /' || echo "  $(YELLOW)Нет локальных доменов$(NC)"

.DEFAULT_GOAL := help