#!/usr/bin/env bash
set -e

PORT="${PORT:-8080}"

# Bind Apache to Render's dynamic $PORT
sed -ri "s/Listen 80/Listen ${PORT}/g" /etc/apache2/ports.conf
sed -ri "s/<VirtualHost \*:80>/<VirtualHost *:${PORT}>/g" /etc/apache2/sites-available/000-default.conf

# Run database migrations automatically
php spark migrate --force || true

exec apache2-foreground
