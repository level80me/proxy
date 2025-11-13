#!/bin/sh
set -e

if [ -z "$DOMAIN" ]; then
  echo "❌ Укажите домен через переменную DOMAIN"
  exit 1
fi

if [ -z "$PORT" ]; then
  PORT=5173
fi

CERT_TYPE="${CERT_TYPE:-wildcard}"

# Определяем путь к сертификату
if [ "$CERT_TYPE" = "wildcard" ]; then
  # Извлекаем базовый домен из поддомена
  BASE_DOMAIN=$(echo "$DOMAIN" | sed -E 's/^[^.]+\.//')
  CERT_PATH="/certs/_wildcard.${BASE_DOMAIN}.pem"
  KEY_PATH="/certs/_wildcard.${BASE_DOMAIN}-key.pem"
else
  # Используем индивидуальный сертификат
  CERT_PATH="/certs/${DOMAIN}.pem"
  KEY_PATH="/certs/${DOMAIN}-key.pem"
fi

cat > "/config/${DOMAIN}.caddy" << EOF
# Автоматически сгенерированная конфигурация для ${DOMAIN}
# Порт: ${PORT}
# Сертификат: ${CERT_TYPE}

${DOMAIN} {
    tls ${CERT_PATH} ${KEY_PATH}
    
    reverse_proxy host.docker.internal:${PORT} {
        header_up Host {host}
        header_up X-Real-IP {remote_host}
        header_up X-Forwarded-For {remote_host}
        header_up X-Forwarded-Proto {scheme}
    }
}

http://${DOMAIN} {
    redir https://{host}{uri} permanent
}
EOF

echo "✅ Конфигурация создана: /config/${DOMAIN}.caddy"
echo "   Домен: ${DOMAIN}"
echo "   Порт: ${PORT}"
echo "   Сертификат: ${CERT_TYPE}"
