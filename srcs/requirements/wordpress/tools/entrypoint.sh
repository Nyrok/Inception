#!/bin/sh
set -e

DB_PASSWORD="$(cat /run/secrets/db_password)"
. /run/secrets/credentials   # WP_ADMIN_PASSWORD, WP_USER_PASSWORD

cd /var/www/html

# Wait for MariaDB.
until mariadb -h mariadb -u "$MYSQL_USER" -p"$DB_PASSWORD" -e 'SELECT 1' >/dev/null 2>&1; do
    echo "waiting for mariadb..."; sleep 2
done

# First start only: download, configure and install WordPress.
if [ ! -f wp-config.php ]; then
    wp core download --allow-root
    wp config create --allow-root \
        --dbname="$MYSQL_DATABASE" --dbuser="$MYSQL_USER" --dbpass="$DB_PASSWORD" --dbhost=mariadb
    wp core install --allow-root \
        --url="https://$DOMAIN_NAME" --title="$WP_TITLE" \
        --admin_user="$WP_ADMIN_USER" --admin_password="$WP_ADMIN_PASSWORD" \
        --admin_email="$WP_ADMIN_EMAIL" --skip-email
    wp user create --allow-root "$WP_USER" "$WP_USER_EMAIL" \
        --role=author --user_pass="$WP_USER_PASSWORD"
    chown -R www-data:www-data /var/www/html
fi

exec "$@"
