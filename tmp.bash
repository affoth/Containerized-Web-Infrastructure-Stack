#!/bin/sh
set -eu

WP_PATH="/var/www/html"
DB_HOST="${DB_HOST:-mariadb}"
DB_PORT="${DB_PORT:-3306}"
WORDPRESS_USER_ROLE="${WORDPRESS_USER_ROLE:-author}"

# Required environment variables
: "${DOMAIN_NAME:?Missing DOMAIN_NAME}"
: "${DB:?Missing DB}"
: "${DB_USER:?Missing DB_USER}"
: "${WORDPRESS_TITLE:?Missing WORDPRESS_TITLE}"
: "${WORDPRESS_ADMIN_USER:?Missing WORDPRESS_ADMIN_USER}"
: "${WORDPRESS_ADMIN_EMAIL:?Missing WORDPRESS_ADMIN_EMAIL}"
: "${WORDPRESS_USER:?Missing WORDPRESS_USER}"
: "${WORDPRESS_USER_EMAIL:?Missing WORDPRESS_USER_EMAIL}"

read_secret() {
	file="$1"

	if [ ! -r "$file" ]; then
		echo "Error: cannot read secret file: $file" >&2
		exit 1
	fi

	cat "$file"
}

DB_PASSWORD="$(read_secret /run/secrets/db_password)"
WP_ADMIN_PASSWORD="$(read_secret /run/secrets/wp_admin_password)"
WP_USER_PASSWORD="$(read_secret /run/secrets/wp_user_password)"

export DB_PASSWORD

if echo "$WORDPRESS_ADMIN_USER" | grep -Eiq 'admin|administrator'; then
	echo "Error: WORDPRESS_ADMIN_USER must not contain admin or administrator" >&2
	exit 1
fi

mkdir -p "$WP_PATH"
chown -R www-data:www-data "$WP_PATH"

echo "Waiting for MariaDB at ${DB_HOST}:${DB_PORT}..."

i=1
while [ "$i" -le 60 ]; do
	if nc -z "$DB_HOST" "$DB_PORT"; then
		echo "MariaDB port is reachable."
		break
	fi

	echo "MariaDB is not ready yet... attempt $i/60"
	i=$((i + 1))
	sleep 2
done

if [ "$i" -gt 60 ]; then
	echo "Error: MariaDB did not become reachable." >&2
	exit 1
fi

cd "$WP_PATH"

if [ ! -f "$WP_PATH/wp-load.php" ]; then
	echo "Downloading WordPress..."
	wp core download \
		--allow-root \
		--path="$WP_PATH"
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
fi

echo "Checking database connection..."

i=1
while [ "$i" -le 60 ]; do
	if php -r '
		$mysqli = @new mysqli(
			getenv("DB_HOST") ?: "mariadb",
			getenv("DB_USER"),
			getenv("DB_PASSWORD"),
			getenv("DB"),
			(int)(getenv("DB_PORT") ?: 3306)
		);
		exit($mysqli->connect_errno ? 1 : 0);
	'; then
		echo "Database connection works."
		break
	fi

	echo "Database is not ready for WordPress yet... attempt $i/60"
	i=$((i + 1))
	sleep 2
done

if [ "$i" -gt 60 ]; then
	echo "Error: WordPress could not connect to the database." >&2
	exit 1
fi

if ! wp core is-installed --allow-root --path="$WP_PATH" >/dev/null 2>&1; then
	echo "Installing WordPress..."
	wp core install \
		--allow-root \
		--path="$WP_PATH" \
		--url="https://${DOMAIN_NAME}" \
		--title="$WORDPRESS_TITLE" \
		--admin_user="$WORDPRESS_ADMIN_USER" \
		--admin_password="$WP_ADMIN_PASSWORD" \
		--admin_email="$WORDPRESS_ADMIN_EMAIL" \
		--skip-email
else
	echo "WordPress is already installed."
fi

if ! wp user get "$WORDPRESS_USER" --allow-root --path="$WP_PATH" >/dev/null 2>&1; then
	echo "Creating WordPress user: $WORDPRESS_USER"
	wp user create "$WORDPRESS_USER" "$WORDPRESS_USER_EMAIL" \
		--allow-root \
		--path="$WP_PATH" \
		--user_pass="$WP_USER_PASSWORD" \
		--role="$WORDPRESS_USER_ROLE"
else
	echo "WordPress user already exists: $WORDPRESS_USER"
fi

chown -R www-data:www-data "$WP_PATH"

echo "Starting php-fpm..."
exec "$@"
