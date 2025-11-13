# Caddy Reverse Proxy для локальной разработки

Этот репозиторий содержит конфигурацию Caddy для проксирования HTTPS запросов на локальные сервисы разработки.

**Особенности:**

- 🐳 Всё работает в Docker — не нужно устанавливать Caddy или mkcert на хост
- 🔐 Генерация SSL сертификатов через Docker контейнер
- 🌐 Wildcard сертификат для всех поддоменов `*.level80.test`
- 🚀 Простое управление через Makefile
- 🔒 Доверенные сертификаты без предупреждений браузера
- 📁 Модульная система конфигурации через `Caddyfile.d/`

## Быстрый старт

### Предварительные требования

Убедитесь, что установлен Docker:

```bash
docker --version
docker compose version
```

### Первый запуск (для новых разработчиков)

**Шаг 1: Клонируйте репозиторий**

```bash
git clone git@github.com:level80me/proxy.git
cd proxy
```

**Шаг 2: Настройте HTTPS (одна команда)**

```bash
make setup-https
```

Эта команда автоматически:

- ✅ Создаст wildcard сертификат `*.level80.test` в Docker контейнере
- ✅ Извлечёт Root CA из Docker volume
- ✅ Установит Root CA в систему (потребуется ввести пароль администратора)
- ✅ Настроит доверие для всех поддоменов `*.level80.test`

> **Примечание:** Root CA устанавливается один раз. После этого все поддомены `*.level80.test` будут автоматически доверенными.

**Шаг 3: Добавьте нужные домены**

```bash
# Добавить домен для вашего приложения
make domain DOMAIN=id.level80.test PORT=5173
make domain DOMAIN=api.level80.test PORT=3000
make domain DOMAIN=admin.level80.test PORT=8080
```

Каждая команда автоматически:

- Создаст конфиг-файл в `Caddyfile.d/`
- Добавит домен в `/etc/hosts`
- Настроит проксирование на указанный порт

**Шаг 4: Запустите Caddy**

```bash
make up     # Запустить Caddy в Docker
make logs   # Посмотреть логи (Ctrl+C для выхода)
```

**Готово!** 🎉

Откройте https://id.level80.test, https://api.level80.test и т.д. — браузер не будет показывать предупреждения о сертификате.

> **Важно:** После установки Root CA может потребоваться перезапустить браузер.

## Управление доменами

### Добавление нового домена (рекомендуется)

Команда `make domain` создает всё необходимое для нового домена:

```bash
# Добавить домен с указанным портом
make domain DOMAIN=myapp.level80.test PORT=3000

# Порт по умолчанию 5173
make domain DOMAIN=frontend.level80.test
```

Эта команда автоматически:

- ✅ Создает Caddy конфиг в `Caddyfile.d/myapp.level80.test.caddy`
- ✅ Добавляет домен в `/etc/hosts` (127.0.0.1)
- ✅ Использует wildcard сертификат `*.level80.test`
- ✅ Настраивает проксирование на `host.docker.internal:PORT`

После добавления домена:

```bash
make restart   # Перезапустить Caddy для применения изменений
```

### Создание только конфига

Если нужен только конфиг-файл без добавления в `/etc/hosts`:

```bash
make config DOMAIN=api.level80.test PORT=3000
```

### Ручное редактирование конфигов

Все конфиги доменов находятся в `Caddyfile.d/*.caddy`. Можно редактировать их вручную для тонкой настройки:

```bash
# Отредактировать конфиг домена
nano Caddyfile.d/myapp.level80.test.caddy
```

```caddyfile
myapp.level80.test {
    tls /certs/_wildcard.level80.test.pem /certs/_wildcard.level80.test-key.pem

    reverse_proxy host.docker.internal:3000 {
        header_up Host {host}
        header_up X-Real-IP {remote_host}
    }
}
```

> **Важно:** Главный `Caddyfile` редактировать не нужно — он автоматически импортирует все `*.caddy` файлы из `Caddyfile.d/`

После редактирования: `make restart`

## Управление сертификатами

### Wildcard сертификат (уже настроен)

После запуска `make setup-https` у вас уже есть wildcard сертификат `*.level80.test`, который покрывает:

- ✅ `id.level80.test`
- ✅ `api.level80.test`
- ✅ `admin.level80.test`
- ✅ Любой другой поддомен `*.level80.test`

**Не нужно создавать новые сертификаты для каждого поддомена!**

### Создание сертификата для другого домена

Если нужен сертификат для другого домена (не `*.level80.test`):

```bash
# Для конкретного домена
make cert DOMAIN=example.com

# Для wildcard другого домена
make cert DOMAIN="*.example.com"

# Установить Root CA (если еще не установлен)
make install-ca
```

### Проверка сертификатов

```bash
make list-certs    # Показать все созданные сертификаты
```

### Удаление всех сертификатов

```bash
make clean-certs   # Удалить все сертификаты и Docker volume
```

> **Внимание:** После удаления сертификатов нужно заново запустить `make setup-https`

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
├── Caddyfile                         # 🔹 Главный файл (не редактируем!)
│                                     #    Автоматически импортирует: import Caddyfile.d/*.caddy
├── Caddyfile.d/                      # 📁 Модульные конфиги доменов
│   ├── .gitignore                    #    Игнорирует *.caddy файлы
│   ├── .gitkeep
│   ├── id.level80.test.caddy         # ✏️ Конфиг для id.level80.test (редактируем при необходимости)
│   ├── api.level80.test.caddy        # ✏️ Конфиг для api.level80.test
│   └── *.caddy.example               #    Примеры конфигов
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

> **Важно:** Главный `Caddyfile` редактировать не нужно! Он содержит только глобальные настройки и импорт.
> Все конфиги доменов создаются в `Caddyfile.d/` через `make domain` или вручную.

## Примеры использования

### Пример 1: Добавление нового поддомена level80.test

```bash
# У вас уже есть wildcard сертификат после make setup-https
# Просто добавьте новый домен:

make domain DOMAIN=blog.level80.test PORT=4000
make restart

# Готово! Откройте https://blog.level80.test
```

### Пример 2: Настройка для нескольких приложений

```bash
# Frontend на порту 5173
make domain DOMAIN=app.level80.test PORT=5173

# API на порту 3000
make domain DOMAIN=api.level80.test PORT=3000

# Admin панель на порту 8080
make domain DOMAIN=admin.level80.test PORT=8080

# Применить изменения
make restart

# Откройте:
# - https://app.level80.test
# - https://api.level80.test
# - https://admin.level80.test
```

### Пример 3: Работа с другими доменами (не level80.test)

```bash
# 1. Создать сертификат для нового домена
make cert DOMAIN=myproject.test

# 2. Установить Root CA (если еще не установлен)
make install-ca

# 3. Создать конфиг вручную в Caddyfile.d/myproject.test.caddy
# 4. Добавить в /etc/hosts: echo "127.0.0.1 myproject.test" | sudo tee -a /etc/hosts
# 5. Перезапустить Caddy: make restart
```

### Пример 4: Ручное редактирование с CORS

```bash
nano Caddyfile.d/api.level80.test.caddy
```

```caddyfile
api.level80.test {
    tls /certs/_wildcard.level80.test.pem /certs/_wildcard.level80.test-key.pem

    @cors_preflight method OPTIONS
    handle @cors_preflight {
        header Access-Control-Allow-Origin "*"
        header Access-Control-Allow-Methods "GET, POST, PUT, DELETE, OPTIONS"
        respond 204
    }

    reverse_proxy host.docker.internal:3000
    header Access-Control-Allow-Origin "*"
}
```

```bash
make restart
```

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

Убедитесь, что в конфигах доменов (`Caddyfile.d/*.caddy`) используется `host.docker.internal` вместо `localhost`:

```caddyfile
# ✅ Правильно для Docker
reverse_proxy host.docker.internal:5173

# ❌ Не работает в Docker
reverse_proxy localhost:5173
```

> Команда `make domain` автоматически использует правильный адрес `host.docker.internal`

### Сертификат не доверенный

```bash
# Переустановить Root CA
make install-ca

# Или создать заново всё
make clean-certs
make setup-https

# После установки перезапустите браузер
```

### Домен не резолвится

Проверьте `/etc/hosts`:

```bash
cat /etc/hosts | grep level80.test
```

Должны быть записи вида:

```
127.0.0.1 id.level80.test
127.0.0.1 api.level80.test
```

Если нет, добавьте через `make domain` или вручную:

```bash
echo "127.0.0.1 myapp.level80.test" | sudo tee -a /etc/hosts
```

### Caddy не видит изменения в конфиге

```bash
# Перезапустите Caddy после изменения Caddyfile.d/*.caddy
make restart

# Проверьте логи на ошибки
make logs
```

### Docker контейнер не запускается

```bash
# Проверьте что порты 80 и 443 свободны
make check-ports

# Посмотрите логи
docker logs caddy-proxy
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

## Шпаргалка команд

### Первый запуск (для новых разработчиков)

```bash
git clone git@github.com:level80me/proxy.git
cd proxy
make setup-https                                  # Всё настроит автоматически
make domain DOMAIN=id.level80.test PORT=5173     # Добавить домен
make up                                           # Запустить Caddy

# Откройте https://id.level80.test ✅
```

### Добавить новый поддомен \*.level80.test

```bash
make domain DOMAIN=api.level80.test PORT=3000
make restart

# Откройте https://api.level80.test ✅
```

### Добавить другой домен (не level80.test)

```bash
make cert DOMAIN=myproject.test               # Создать сертификат
make install-ca                               # Установить CA (если еще не установлен)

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
