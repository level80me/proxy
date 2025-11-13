# Caddy Reverse Proxy для локальной разработки

Этот репозиторий содержит конфигурацию Caddy для проксирования HTTPS запросов на локальные сервисы разработки.

**Особенности:**

- 🐳 Всё работает в Docker — не нужно устанавливать Caddy или mkcert на хост
- 🔐 Генерация SSL сертификатов через Docker контейнер
- 🌐 Wildcard сертификат для всех поддоменов `*.level80.test`
- 🚀 Простое управление через Makefile
- 🔒 Доверенные сертификаты без предупреждений браузера

## Быстрый старт

### Предварительные требования

Убедитесь, что установлен Docker:

```bash
docker --version
docker compose version
```

### 1. Настройка HTTPS

Для начала работы создайте wildcard SSL сертификат через Docker:

```bash
# Базовая настройка (создаст wildcard сертификат для *.level80.test и установит CA)
make setup-https

# Или создайте сертификат для конкретного домена
make cert DOMAIN=mocourses.test
make cert DOMAIN=mojournal.test

# Или wildcard для другого домена
make cert DOMAIN="*.example.test"

# После первого создания сертификата установите Root CA в систему (один раз)
make install-ca
```

**Важно:**

- Root CA нужно установить только один раз, чтобы браузер доверял всем сертификатам
- Wildcard сертификат `*.level80.test` покрывает все поддомены: `id.level80.test`, `api.level80.test`, `admin.level80.test` и т.д.

### 2. Добавьте домены

Используйте команду `make domain` для автоматической настройки домена:

```bash
# Создать домен с конфигом (wildcard сертификат уже есть)
make domain DOMAIN=id.level80.test PORT=5173
make domain DOMAIN=api.level80.test PORT=3000
make domain DOMAIN=admin.level80.test PORT=8080
```

Это автоматически:

- Создаст конфиг-файл в `Caddyfile.d/`
- Добавит домен в `/etc/hosts`
- Настроит проксирование на нужный порт

### 3. Запуск прокси

```bash
make up     # Запустить Caddy в Docker
make logs   # Посмотреть логи
make down   # Остановить
```

Откройте https://id.level80.test, https://api.level80.test и т.д.!

## Управление доменами

### Быстрое добавление домена

Команда `make domain` создает всё необходимое для нового домена:

```bash
# Добавить домен с портом
make domain DOMAIN=api.level80.test PORT=3000

# Порт по умолчанию 5173
make domain DOMAIN=admin.level80.test
```

Эта команда автоматически:

- Создает Caddy конфиг в `Caddyfile.d/`
- Добавляет домен в `/etc/hosts`
- Использует wildcard сертификат

### Создание только конфига

Если нужен только конфиг-файл без добавления в `/etc/hosts`:

```bash
make config DOMAIN=api.level80.test PORT=3000
```

### Ручное редактирование

Все конфиги находятся в `Caddyfile.d/*.caddy`. Можно редактировать их вручную или использовать `*.caddy.example` как шаблон.

## Управление сертификатами

### Создание сертификата для другого домена

Wildcard сертификат `*.level80.test` уже покрывает все поддомены. Для других доменов:

```bash
# Для конкретного домена
make cert DOMAIN=example.com

# Для wildcard другого домена
make cert DOMAIN="*.example.com"
```

### Установка Root CA (один раз)

После создания первого сертификата установите Root CA:

```bash
make install-ca
```

Это нужно сделать **один раз**. После установки может потребоваться перезапуск браузера.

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

```bash
make up          # Запустить Caddy в Docker
make down        # Остановить Caddy
make restart     # Перезапустить Caddy
make logs        # Показать логи
make status      # Статус контейнера
make check-ports # Проверить какие порты заняты
```

## Структура файлов

```
.
├── .gitignore                        # Игнорируемые файлы (Docker volumes)
├── Caddyfile                         # Главный файл - импортирует модули
├── Caddyfile.d/                      # Модульные конфиги (автогенерируются)
│   ├── .gitignore                    # Игнорирует *.caddy
│   ├── .gitkeep
│   ├── id.level80.test.caddy         # Конфиг для id.level80.test (не в git)
│   └── *.caddy.example               # Примеры конфигов
├── docker-compose.yml                # Docker Compose конфигурация
├── Dockerfile.mkcert                 # Docker образ для сертификатов
├── Dockerfile.config                 # Docker образ для генерации конфигов
├── Makefile                          # Команды для управления
├── README.md                         # Документация
├── scripts/
│   ├── generate-cert.sh              # Скрипт генерации сертификатов
│   └── generate-caddy-config.sh      # Скрипт генерации конфигов
└── certs/                            # SSL сертификаты (монтируются в контейнер)
    ├── .gitignore                    # Игнорирует *.pem и *.key
    ├── .gitkeep
    ├── rootCA.pem                    # Root CA (извлекается из Docker, не в git)
    ├── _wildcard.level80.test.pem    # Wildcard сертификат (не в git)
    └── _wildcard.level80.test-key.pem # Wildcard ключ (не в git)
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

### Настройка для нескольких поддоменов level80.test

```bash
# Wildcard сертификат уже покрывает все поддомены!
# Просто добавьте их в /etc/hosts

echo "127.0.0.1 id.level80.test" | sudo tee -a /etc/hosts
echo "127.0.0.1 api.level80.test" | sudo tee -a /etc/hosts
echo "127.0.0.1 admin.level80.test" | sudo tee -a /etc/hosts

# Для разных портов отредактируйте Caddyfile (см. примеры в файле)
```

### Настройка для доменов вне level80.test

```bash
# Создаем сертификаты для других доменов
make cert DOMAIN=mocourses.test
make cert DOMAIN=mojournal.test
make cert DOMAIN="*.sabionline.ru"

# Просмотр созданных сертификатов
make list-certs
```

### Обновление Caddyfile для нового домена

После создания сертификата добавьте конфигурацию в `Caddyfile`:

```caddyfile
mocourses.test {
    # Используйте /certs/ (абсолютный путь в контейнере)
    tls /certs/mocourses.test.pem /certs/mocourses.test-key.pem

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

### Управление Caddy

```bash
make help              # Показать все доступные команды
make up                # Запустить Caddy в Docker
make down              # Остановить Caddy
make restart           # Перезапустить Caddy
make logs              # Показать логи
make status            # Статус контейнера
make check-ports       # Проверить какие порты заняты
```

### Управление доменами и сертификатами

```bash
make setup-https           # Создать wildcard сертификат *.level80.test + установка CA
make domain DOMAIN=... PORT=...  # Создать домен с конфигом (всё в одной команде)
make config DOMAIN=... PORT=...  # Создать только конфиг для домена
make cert DOMAIN=...       # Создать сертификат для домена (через Docker)
make install-ca            # Установить Root CA в систему (один раз)
make list-certs            # Показать все сертификаты
make clean-certs           # Удалить все сертификаты
````

## Требования

- macOS / Linux / Windows
- Docker и Docker Compose
- **Не нужно устанавливать mkcert или Caddy** — всё работает в контейнерах!

## Решение проблем

### Порт 443 или 80 занят

```bash
# Проверить что занимает порты
make check-ports

# Остановить Docker контейнер
make down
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

### Docker-based архитектура

1. **Сертификаты генерируются в Docker контейнере** через `mkcert` и сохраняются в `./certs/`
2. **Root CA сохраняется в Docker volume** (`mkcert_ca`) и переиспользуется для всех сертификатов
3. **Root CA устанавливается на хост-машину** один раз через `make install-ca`
4. **Папка `certs/` монтируется в Caddy контейнер** как read-only том
5. **Caddy в контейнере читает сертификаты** из `/certs/`
6. **Доступ к локальным сервисам** через `host.docker.internal` (Docker автоматически маппит на IP хост-машины)

### Почему это работает

- `mkcert` в Docker создает локальный CA и сохраняет его в volume
- Root CA устанавливается в систему хост-машины один раз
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
make setup-https                          # Создать wildcard сертификат *.level80.test
make domain DOMAIN=id.level80.test PORT=5173   # Создать конфиг для домена
make up                                   # Запустить Caddy
```

Откройте https://id.level80.test

### Добавить новый поддомен level80.test

```bash
# Одна команда делает всё!
make domain DOMAIN=api.level80.test PORT=3000
make restart  # Перезапустить Caddy
```

Откройте https://api.level80.test

### Добавить домен вне level80.test

```bash
# 1. Создать сертификат
make cert DOMAIN=newproject.test

# 2. Создать конфиг (укажите CERT_TYPE=individual)
make config DOMAIN=newproject.test PORT=3000 CERT_TYPE=individual

# 3. Перезапустить
make restart
```

# 3. Перезапустить Caddy

make restart

````

**Важно:** В Caddyfile используйте `/certs/` (абсолютный путь в контейнере), а не `./certs/`

### Ежедневная работа

```bash
make up       # Запустить прокси
make down     # Остановить прокси
make logs     # Посмотреть логи
make restart  # Перезапустить после изменений в Caddyfile
````

### Отладка

```bash
make status       # Статус контейнера
make check-ports  # Какие порты заняты
make list-certs   # Какие сертификаты созданы
```
