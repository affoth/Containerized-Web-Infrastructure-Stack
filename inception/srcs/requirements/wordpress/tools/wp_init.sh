#!/bin/sh -eu

WP_PATH="/var/www/html"
DB_HOST="mariadb"
DB_PORT="3306"

DB_PASSWORD="$(tr -d '\r\n' < /run/secrets/db_password)"
WP_ADMIN_PASSWORD="$(tr -d '\r\n' < /run/secrets/wp_admin_password)"
WP_USER_PASSWORD="$(tr -d '\r\n' < /run/secrets/wp_user_password)"

mkdir -p "$WP_PATH"
chown -R www-data:www-data "$WP_PATH"

i=1
while ! nc -z "$DB_HOST" "$DB_PORT"; do
	if [ "$i" -gt 60 ]; then
		echo "Error: MariaDB is not reachable" >&2
		exit 1
	fi

	i=$((i + 1))
	sleep 1
done

cd "$WP_PATH"

if [ ! -f "$WP_PATH/wp-load.php" ]; then
	echo "Downloading WP..."
	wp core download \
		--allow-root \
		--path="$WP_PATH"
else
	echo "WP is already downloaded."
fi

if [ ! -f "$WP_PATH/wp-config.php" ]; then
	echo "Creating wp-config.php..."
	wp config create \
		--allow-root \
		--path="$WP_PATH" \
		--dbname="$DB" \
		--dbuser="$DB_USER" \
		--dbpass="$DB_PASSWORD" \
		--dbhost="${DB_HOST}:${DB_PORT}" \
		--skip-check
else
	echo "wp-config.php already exist."
fi


if ! wp core is-installed --allow-root --path="$WP_PATH" >/dev/null 2>&1; then
	echo "Installing WP..."
	wp core install \
		--allow-root \
		--path="$WP_PATH" \
		--url="https://${DOMAIN_NAME}" \
		--title="$WP_TITLE" \
		--admin_user="$WP_ADMIN_USER" \
		--admin_password="$WP_ADMIN_PASSWORD" \
		--admin_email="$WP_ADMIN_EMAIL" \
		--skip-email
else
	echo "WP is already installed."
fi

if ! wp user get "$WP_USER" --allow-root --path="$WP_PATH" >/dev/null 2>&1; then
	echo "Creating WP user: $WP_USER"
	wp user create "$WP_USER" "$WP_USER_EMAIL" \
		--allow-root \
		--path="$WP_PATH" \
		--user_pass="$WP_USER_PASSWORD" \
		--role="$WP_USER_ROLE"
else
	echo "WP user already exists: $WP_USER"
fi

chown -R www-data:www-data "$WP_PATH"

exec "$@"
