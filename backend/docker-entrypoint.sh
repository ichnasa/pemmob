#!/usr/bin/env bash
set -e

PORT="${PORT:-8080}"

# Buat .env default jika belum ada (mis. saat deploy di Render tanpa file .env)
if [ ! -f /var/www/html/.env ]; then
  cat > /var/www/html/.env <<EOF
CI_ENVIRONMENT = ${CI_ENVIRONMENT:-production}
app.baseURL = '${APP_BASE_URL:-https://pemmob.onrender.com/}'
database.default.database = ${DB_DATABASE:-database.sqlite}
database.default.DBDriver = ${DB_DRIVER:-SQLite3}
database.default.DBPrefix =
EOF
fi

# Bind Apache to Render's dynamic $PORT
sed -ri "s/Listen 80/Listen ${PORT}/g" /etc/apache2/ports.conf
sed -ri "s/<VirtualHost \*:80>/<VirtualHost *:${PORT}>/g" /etc/apache2/sites-available/000-default.conf

# Run database migrations automatically
php spark migrate --force || true

# Pastikan www-data memiliki izin tulis ke database.sqlite, logs, dan uploads
chown -R www-data:www-data /var/www/html/writable /var/www/html/public/uploads

exec apache2-foreground
