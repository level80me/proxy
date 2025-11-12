#!/bin/sh
set -e

if [ -z "$DOMAIN" ]; then
  echo "❌ Укажите домен через переменную DOMAIN"
  echo "Использование: docker compose run --rm mkcert"
  exit 1
fi

echo "🔐 Генерация сертификата для $DOMAIN..."

# Инициализируем mkcert CA если еще не создан
if [ ! -f /root/.local/share/mkcert/rootCA.pem ]; then
  echo "📝 Инициализация локального CA..."
  CAROOT=/root/.local/share/mkcert mkcert -install
fi

# Генерируем сертификат
cd /certs
CAROOT=/root/.local/share/mkcert mkcert "$DOMAIN"

echo "✅ Сертификат создан:"
echo "   /certs/$DOMAIN.pem"
echo "   /certs/$DOMAIN-key.pem"

# Показываем информацию о rootCA для установки на хост-машину
echo ""
echo "📋 Для доверия сертификатам на хост-машине:"
echo "   1. Скопируйте rootCA.pem из контейнера:"
echo "      docker cp \$(docker compose ps -q mkcert):/root/.local/share/mkcert/rootCA.pem ./certs/"
echo "   2. Установите его в систему (macOS):"
echo "      sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain ./certs/rootCA.pem"
