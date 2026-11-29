#!/usr/bin/env sh
set -eu

export PORT="${PORT:-8080}"
envsubst '${PORT}' < /etc/nginx/templates/default.conf.template > /etc/nginx/sites-available/default

if [ "${DB_CONNECTION:-sqlite}" = "sqlite" ]; then
  DB_PATH="${DB_DATABASE:-/var/www/html/database/database.sqlite}"
  mkdir -p "$(dirname "$DB_PATH")"
  touch "$DB_PATH"
  chown www-data:www-data "$DB_PATH"
fi

php artisan storage:link || true
php artisan migrate --force
if [ "${SEED_ON_BOOT:-false}" = "true" ]; then
  php artisan db:seed --force
fi
php artisan config:cache
php artisan route:cache
php artisan view:cache

php-fpm -D
exec nginx -g 'daemon off;'
