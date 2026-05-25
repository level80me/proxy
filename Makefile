.PHONY: help up down restart logs status check-ports clean-certs setup-https cert cert-wildcard install-ca domain config list-certs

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

check-ports: ## Проверить какие порты используются
	@echo "$(BLUE)Используемые порты:$(NC)"
	@echo "$(YELLOW)Порт 443 (Caddy HTTPS):$(NC)"
	@lsof -Pi :443 -sTCP:LISTEN || echo "  $(GREEN)Свободен$(NC)"
	@echo "$(YELLOW)Порт 80 (Caddy HTTP):$(NC)"
	@lsof -Pi :80 -sTCP:LISTEN || echo "  $(GREEN)Свободен$(NC)"

# ============================================
# Очистка
# ============================================

clean-certs: ## Удалить SSL сертификаты
	@echo "$(YELLOW)Удаление SSL сертификатов...$(NC)"
	rm -rf certs
	@echo "$(GREEN)✓ Сертификаты удалены$(NC)"

# ============================================
# Утилиты (управление сертификатами)
# ============================================

setup-https: ## Настроить HTTPS для локальной разработки (*.level80.test wildcard)
	@$(MAKE) cert DOMAIN="*.level80.test"
	@$(MAKE) install-ca
	@echo ""
	@echo "$(GREEN)✓ HTTPS настроен успешно!$(NC)"
	@echo ""
	@echo "$(YELLOW)📝 Wildcard сертификат покрывает все поддомены:$(NC)"
	@echo "  ✅ id.level80.test"
	@echo "  ✅ api.level80.test"
	@echo "  ✅ admin.level80.test"
	@echo "  ✅ любой-другой.level80.test"
	@echo ""
	@echo "$(BLUE)Теперь можете запустить Caddy:$(NC)"
	@echo "  $(GREEN)make up$(NC)     # Запустить Caddy в Docker"
	@echo "  $(GREEN)make logs$(NC)   # Посмотреть логи"

cert: ## Создать сертификат через Docker (использование: make cert DOMAIN=example.test)
ifndef DOMAIN
	@echo "$(YELLOW)❌ Укажите домен: make cert DOMAIN=example.test$(NC)"
	@exit 1
endif
	@echo "$(YELLOW)🔐 Создание сертификата для $(DOMAIN)...$(NC)"
	@mkdir -p certs
	@docker compose build mkcert
	@docker compose run --rm -e DOMAIN=$(DOMAIN) mkcert
	@# Извлекаем актуальный rootCA.pem из Docker volume и обновляем, если изменился
	@echo "$(YELLOW)📝 Проверка rootCA.pem...$(NC)"
	@docker run --rm -v mkcert_ca:/root/.local/share/mkcert alpine cat /root/.local/share/mkcert/rootCA.pem > certs/rootCA.tmp 2>/dev/null || \
		docker compose run --rm --entrypoint sh mkcert -c "cat /root/.local/share/mkcert/rootCA.pem" > certs/rootCA.tmp 2>/dev/null || true
	@if [ -f certs/rootCA.tmp ] && [ -s certs/rootCA.tmp ]; then \
		if ! diff -q certs/rootCA.pem certs/rootCA.tmp >/dev/null 2>&1; then \
			mv certs/rootCA.tmp certs/rootCA.pem; \
			echo "$(YELLOW)⚠️  Root CA изменился! Выполните: make install-ca$(NC)"; \
		else \
			rm -f certs/rootCA.tmp; \
		fi; \
	fi
	@if echo "$(DOMAIN)" | grep -q '^\*\.'; then \
		echo "$(YELLOW)📝 Wildcard сертификат не требует записи в /etc/hosts$(NC)"; \
		echo "$(BLUE)Добавьте конкретные домены по необходимости:$(NC)"; \
		BASE_DOMAIN=$$(echo "$(DOMAIN)" | sed 's/^\*\.//'); \
		echo "  echo '127.0.0.1 subdomain.'$$BASE_DOMAIN | sudo tee -a /etc/hosts"; \
	else \
		echo "$(YELLOW)📝 Добавление домена в /etc/hosts...$(NC)"; \
		grep -q "$(DOMAIN)" /etc/hosts || echo "127.0.0.1 $(DOMAIN)" | sudo tee -a /etc/hosts; \
	fi
	@echo "$(GREEN)✅ Сертификат для $(DOMAIN) создан!$(NC)"

cert-wildcard: ## Создать wildcard сертификат (использование: make cert-wildcard DOMAIN=mojournal.test)
ifndef DOMAIN
	@echo "$(YELLOW)❌ Укажите домен: make cert-wildcard DOMAIN=mojournal.test$(NC)"
	@exit 1
endif
	@$(MAKE) cert DOMAIN="*.$(DOMAIN)"

install-ca: ## Установить Root CA в систему (нужно выполнить один раз)
	@echo "$(YELLOW)📋 Установка Root CA в систему...$(NC)"
	@if [ ! -f certs/rootCA.pem ]; then \
		echo "$(YELLOW)❌ Файл certs/rootCA.pem не найден!$(NC)"; \
		echo "$(BLUE)Сначала создайте сертификат:$(NC)"; \
		echo "  $(GREEN)make setup-https$(NC) или $(GREEN)make cert DOMAIN=...$(NC)"; \
		exit 1; \
	fi
	@if ! openssl x509 -in certs/rootCA.pem -noout 2>/dev/null; then \
		echo "$(YELLOW)❌ Файл certs/rootCA.pem поврежден или невалидный!$(NC)"; \
		echo "$(BLUE)Попробуйте пересоздать:$(NC)"; \
		echo "  rm certs/rootCA.pem"; \
		echo "  $(GREEN)make cert DOMAIN=\"*.level80.test\"$(NC)"; \
		exit 1; \
	fi
	@echo "$(YELLOW)Установка сертификата в систему (требуется пароль)...$(NC)"
	@sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain certs/rootCA.pem
	@echo "$(GREEN)✅ Root CA установлен$(NC)"
	@echo "$(YELLOW)⚠️  Возможно потребуется перезапустить браузер$(NC)"

domain: ## Создать домен с конфигом (использование: make domain DOMAIN=api.level80.test PORT=3000)
ifndef DOMAIN
	@echo "$(YELLOW)❌ Укажите домен: make domain DOMAIN=api.level80.test PORT=3000$(NC)"
	@exit 1
endif
	@echo "$(BLUE)🚀 Настройка домена $(DOMAIN)...$(NC)"
	@echo ""
	@echo "$(YELLOW)📝 Генерация Caddy конфигурации...$(NC)"
	@mkdir -p Caddyfile.d
	@docker compose build caddy-config
	@docker compose run --rm -e DOMAIN=$(DOMAIN) -e PORT=$(PORT) -e CERT_TYPE=$(CERT_TYPE) caddy-config
	@echo ""
	@echo "$(YELLOW)📝 Добавление домена в /etc/hosts...$(NC)"
	@grep -q "$(DOMAIN)" /etc/hosts || echo "127.0.0.1 $(DOMAIN)" | sudo tee -a /etc/hosts
	@echo ""
	@echo "$(GREEN)✅ Домен $(DOMAIN) настроен!$(NC)"
	@echo "$(BLUE)Конфиг: $(NC)Caddyfile.d/$(DOMAIN).caddy"
	@echo "$(BLUE)Порт: $(NC)$(PORT)"
	@echo ""
	@echo "$(YELLOW)Перезапустите Caddy:$(NC)"
	@echo "  $(GREEN)make restart$(NC)"

config: ## Создать только Caddy конфиг (использование: make config DOMAIN=api.level80.test PORT=3000)
ifndef DOMAIN
	@echo "$(YELLOW)❌ Укажите домен: make config DOMAIN=api.level80.test PORT=3000$(NC)"
	@exit 1
endif
	@echo "$(YELLOW)📝 Генерация Caddy конфигурации для $(DOMAIN)...$(NC)"
	@mkdir -p Caddyfile.d
	@docker compose build caddy-config
	@docker compose run --rm -e DOMAIN=$(DOMAIN) -e PORT=$(PORT) -e CERT_TYPE=$(CERT_TYPE) caddy-config
	@echo "$(GREEN)✅ Конфигурация создана: Caddyfile.d/$(DOMAIN).caddy$(NC)"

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