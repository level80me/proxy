# Caddy Reverse Proxy для локальной разработки

Этот репозиторий содержит конфигурацию Caddy для проксирования HTTPS запросов на локальные сервисы разработки.

## Быстрый старт

### Предварительные требования

Убедитесь, что установлен Docker:

```bash
docker --version
docker compose version
```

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

**Вариант 1: Docker (рекомендуется)**

```bash
make up     # Запустить Caddy в Docker
make logs   # Посмотреть логи
make down   # Остановить
```

**Вариант 2: Локально**

```bash
make dev-proxy  # Запустить Caddy локально
```

Caddy будет слушать порт 443 и проксировать запросы на локальные сервисы.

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

### Docker (рекомендуется)

```bash
make up          # Запустить Caddy
make down        # Остановить Caddy
make restart     # Перезапустить Caddy
make logs        # Показать логи
make status      # Статус контейнера
```

### Локальный запуск (без Docker)

```bash
make dev-proxy      # Запустить Caddy локально
# Ctrl+C для остановки

make stop-proxy     # Остановить из другого терминала
make proxy-status   # Проверить статус
make check-ports    # Проверка всех портов (3000, 5173, 443)
```

## Структура файлов

```
.
├── .gitignore                    # Игнорируемые файлы (Docker volumes)
├── Caddyfile                     # Конфигурация Caddy (монтируется в контейнер)
├── docker-compose.yml            # Docker Compose конфигурация
├── Makefile                      # Команды для управления
├── README.md                     # Документация
└── certs/                        # SSL сертификаты (монтируются в контейнер)
    ├── .gitignore                # Игнорирует *.pem и *.key
    ├── .gitkeep                  # Сохраняет папку в git
    ├── id.level80.test.pem       # Сертификат (генерируется, не в git)
    └── id.level80.test-key.pem   # Ключ (генерируется, не в git)
```

## Примеры использования

### Полный workflow для нового проекта

```bash
# 1. Создать сертификат
make cert DOMAIN=myapp.test

# 2. Добавить конфигурацию в Caddyfile
# (см. раздел "Обновление Caddyfile для нового домена")

# 3. Запустить (или перезапустить) Caddy
make up        # Первый запуск
# или
make restart   # Если уже запущен

# 4. Проверить что работает
curl -I https://myapp.test
```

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

    # Для Docker используйте host.docker.internal
    reverse_proxy host.docker.internal:3001 {
        header_up Host {host}
        header_up X-Real-IP {remote_host}
        header_up X-Forwarded-For {remote_host}
        header_up X-Forwarded-Proto {scheme}
    }

    # Для локального запуска используйте localhost:3001
}

http://mocourses.test {
    redir https://{host}{uri} permanent
}
```

После изменения `Caddyfile` перезапустите Caddy:

````bash
make restart  # Для Docker
# или Ctrl+C и снова make dev-proxy для локального запуска
```## Полезные команды

### Управление

```bash
make help              # Показать все доступные команды

# Docker
make up                # Запустить Caddy в Docker
make down              # Остановить Caddy
make restart           # Перезапустить Caddy
make logs              # Показать логи
make status            # Статус контейнера

# Локальный запуск
make dev-proxy         # Запустить Caddy локально
make stop-proxy        # Остановить Caddy
make proxy-status      # Проверить статус
make check-ports       # Проверить все порты
```

### Сертификаты

```bash
make setup-https       # Быстрая настройка для id.level80.test
make cert DOMAIN=...   # Создать сертификат для домена
make cert-wildcard DOMAIN=...  # Создать wildcard сертификат
make list-certs        # Показать все сертификаты
make clean-certs       # Удалить все сертификаты
````

## Требования

### Для Docker (рекомендуется)

- macOS / Linux / Windows
- Docker и Docker Compose
- Homebrew (для macOS)
- mkcert (устанавливается автоматически через `make setup-https`)

### Для локального запуска

- macOS
- Homebrew
- mkcert (устанавливается автоматически)
- Caddy (устанавливается автоматически)

## Решение проблем

### Порт 443 занят

```bash
# Проверить что занимает порт
make check-ports

# Остановить Docker контейнер
make down

# Или остановить локальный процесс
make stop-proxy
```

### Локальные сервисы не доступны из Docker

Убедитесь, что в `Caddyfile` используется `host.docker.internal` вместо `localhost`:

```caddyfile
# ✅ Правильно для Docker
reverse_proxy host.docker.internal:5173

# ❌ Не работает в Docker
reverse_proxy localhost:5173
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

## Как это работает

### Docker

1. **Сертификаты генерируются на хост-машине** через `mkcert` и сохраняются в `./certs/`
2. **Папка `certs/` монтируется в контейнер** как read-only том
3. **Caddy в контейнере читает сертификаты** из `/certs/`
4. **Доступ к локальным сервисам** через `host.docker.internal` (Docker автоматически маппит на IP хост-машины)

### Почему это работает

- `mkcert` устанавливает локальный CA в систему хост-машины
- Браузер на хост-машине доверяет этому CA
- Caddy использует сертификаты, подписанные этим CA
- Результат: HTTPS работает без предупреждений

## Безопасность

- ✅ Все сертификаты локальные и созданы через mkcert
- ✅ Сертификаты не попадают в git (`.gitignore`)
- ✅ Сертификаты доверенны только на вашей машине
- ✅ Docker контейнер имеет read-only доступ к сертификатам
- ⚠️ Для продакшена используйте настоящие SSL сертификаты (Let's Encrypt)

## Шпаргалка

### Первый запуск

```bash
make setup-https    # Создать сертификат и настроить HTTPS
make up             # Запустить Caddy в Docker
make logs           # Проверить что всё работает
```

Откройте https://id.level80.test

### Добавить новый домен

```bash
# 1. Создать сертификат
make cert DOMAIN=newproject.test

# 2. Добавить в Caddyfile:
# newproject.test {
#     tls ./certs/newproject.test.pem ./certs/newproject.test-key.pem
#     reverse_proxy host.docker.internal:3000
# }

# 3. Перезапустить
make restart
```

### Ежедневная работа

```bash
make up       # Запустить прокси
make down     # Остановить прокси
make logs     # Посмотреть логи
make restart  # Перезапустить после изменений в Caddyfile
```

### Отладка

```bash
make status       # Статус контейнера
make check-ports  # Какие порты заняты
make list-certs   # Какие сертификаты созданы
```
