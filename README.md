# Caddy Reverse Proxy для локальной разработки

Этот репозиторий содержит конфигурацию Caddy для проксирования HTTPS запросов на локальные сервисы разработки.

## Быстрый старт

### 1. Настройка HTTPS

Для начала работы создайте SSL сертификат:

```bash
# Базовая настройка (создаст сертификат для id.level80.test)
make setup-https

# Или создайте сертификат для любого домена
make cert DOMAIN=mocourses.test
make cert DOMAIN=mojournal.test
make cert DOMAIN=id.sabionline.ru
```

### 2. Запуск прокси

```bash
make dev-proxy
```

Caddy будет слушать порт 443 и проксировать запросы на `localhost:5173`.

## Управление сертификатами

### Создание сертификата для конкретного домена

```bash
make cert DOMAIN=example.test
```

Эта команда:

- Установит mkcert (если еще не установлен)
- Создаст SSL сертификат для указанного домена
- Добавит домен в `/etc/hosts`

### Создание wildcard сертификата

```bash
make cert-wildcard DOMAIN=test
```

⚠️ **Важно:** Wildcard сертификат `*.test` покрывает только домены первого уровня:

- ✅ `mocourses.test`
- ✅ `mojournal.test`
- ❌ `id.level80.test` (поддомен 2-го уровня — нужен отдельный сертификат)

### Просмотр созданных сертификатов

```bash
make list-certs
```

Покажет все созданные сертификаты и домены в `/etc/hosts`.

### Удаление всех сертификатов

```bash
make clean-certs
```

## Управление прокси

### Запуск

```bash
make dev-proxy
```

### Остановка

```bash
# В терминале с запущенным прокси: Ctrl+C

# Или из другого терминала:
make stop-proxy
```

### Проверка статуса

```bash
# Статус Caddy и порта 443
make proxy-status

# Проверка всех портов (3000, 5173, 443)
make check-ports
```

## Структура файлов

```
.
├── Caddyfile          # Конфигурация Caddy
├── Makefile           # Команды для управления
├── certs/             # SSL сертификаты (не в git)
│   ├── .gitignore
│   └── .gitkeep
└── README.md
```

## Примеры использования

### Настройка для нескольких доменов

```bash
# Создаем сертификаты для разных проектов
make cert DOMAIN=id.level80.test
make cert DOMAIN=mocourses.test
make cert DOMAIN=mojournal.test
make cert DOMAIN=id.sabionline.ru

# Просмотр созданных сертификатов
make list-certs
```

### Обновление Caddyfile для нового домена

После создания сертификата добавьте конфигурацию в `Caddyfile`:

```caddyfile
mocourses.test {
    tls ./certs/mocourses.test.pem ./certs/mocourses.test-key.pem

    reverse_proxy localhost:3001 {
        header_up Host {host}
        header_up X-Real-IP {remote_host}
        header_up X-Forwarded-For {remote_host}
        header_up X-Forwarded-Proto {scheme}
    }
}

http://mocourses.test {
    redir https://{host}{uri} permanent
}
```

## Полезные команды

```bash
make help              # Показать все доступные команды
make setup-https       # Быстрая настройка для id.level80.test
make cert DOMAIN=...   # Создать сертификат для домена
make list-certs        # Показать все сертификаты
make dev-proxy         # Запустить Caddy
make stop-proxy        # Остановить Caddy
make proxy-status      # Проверить статус
make check-ports       # Проверить все порты
make clean-certs       # Удалить все сертификаты
```

## Требования

- macOS
- Homebrew
- mkcert (устанавливается автоматически через `make setup-https`)
- Caddy (устанавливается автоматически через `make dev-proxy`)

## Решение проблем

### Порт 443 занят

```bash
# Проверить что занимает порт
make check-ports

# Остановить процесс
make stop-proxy
```

### Сертификат не доверенный

```bash
# Переустановить локальный CA
mkcert -install
```

### Домен не резолвится

Проверьте `/etc/hosts`:

```bash
cat /etc/hosts | grep test
```

Должны быть записи вида:

```
127.0.0.1 id.level80.test
127.0.0.1 mocourses.test
```

## Безопасность

- Все сертификаты локальные и созданы через mkcert
- Сертификаты не попадают в git (`.gitignore`)
- Сертификаты доверенны только на вашей машине
- Для продакшена используйте настоящие SSL сертификаты
