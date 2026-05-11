#!/bin/sh
set -eu

DATA_DIR="/var/lib/mysql"
RUNTIME_DIR="/run/mysqld"
SOCKET_PATH="$RUNTIME_DIR/mysqld.sock"

DB_PASSWORD_FILE="/run/secrets/db_password"
DB_ROOT_PASSWORD_FILE="/run/secrets/db_root_password"

log() {
	echo "[mariadb] $*"
}

die() {
	echo "[mariadb] ERROR: $*" >&2
	exit 1
}

read_secret() {
	file="$1"

	if [ ! -f "$file" ]; then
		die "Missing secret: $file"
	fi

	value="$(tr -d '\r\n' < "$file")"

	if [ -z "$value" ]; then
		die "Secret is empty: $file"
	fi

	printf '%s' "$value"
}

validate_identifier() {
	name="$1"
	value="$2"

	case "$value" in
		""|*[!A-Za-z0-9_]*)
			die "$name may only contain letters, numbers, and underscores"
			;;
	esac
}

sql_escape_string() {
	printf '%s' "$1" | sed "s/\\\\/\\\\\\\\/g; s/'/''/g"
}

wait_for_mariadb() {
	i=0

	while [ "$i" -lt 30 ]; do
		if mysqladmin --protocol=socket --socket="$SOCKET_PATH" ping >/dev/null 2>&1; then
			return 0
		fi
		sleep 1
		i=$((i + 1))
	done

	return 1
}

stop_temp_mariadb() {
	if [ "${TEMP_PID:-}" ]; then
		kill "$TEMP_PID" >/dev/null 2>&1 || true
	fi
}

if [ -z "${MYSQL_DATABASE:-}" ]; then
	die "MYSQL_DATABASE is required"
fi

if [ -z "${MYSQL_USER:-}" ]; then
	die "MYSQL_USER is required"
fi

validate_identifier "MYSQL_DATABASE" "$MYSQL_DATABASE"
validate_identifier "MYSQL_USER" "$MYSQL_USER"

DB_PASSWORD="$(read_secret "$DB_PASSWORD_FILE")"
DB_ROOT_PASSWORD="$(read_secret "$DB_ROOT_PASSWORD_FILE")"

ESC_DB_PASSWORD="$(sql_escape_string "$DB_PASSWORD")"
ESC_DB_ROOT_PASSWORD="$(sql_escape_string "$DB_ROOT_PASSWORD")"
ESC_MYSQL_USER="$(sql_escape_string "$MYSQL_USER")"

mkdir -p "$DATA_DIR" "$RUNTIME_DIR"
chown mysql:mysql "$RUNTIME_DIR"

if [ ! -d "$DATA_DIR/mysql" ]; then
	log "Initializing MariaDB data directory"

	chown -R mysql:mysql "$DATA_DIR"

	mariadb-install-db \
		--user=mysql \
		--datadir="$DATA_DIR" \
		--skip-test-db \
		>/dev/null

	log "Starting temporary MariaDB server"

	mariadbd \
		--user=mysql \
		--datadir="$DATA_DIR" \
		--skip-networking \
		--socket="$SOCKET_PATH" &

	TEMP_PID="$!"
	trap stop_temp_mariadb INT TERM EXIT

	if ! wait_for_mariadb; then
		die "MariaDB did not become ready in time"
	fi

	log "Creating database and user"

	mysql --protocol=socket --socket="$SOCKET_PATH" -uroot <<-SQL
		CREATE DATABASE IF NOT EXISTS \`$MYSQL_DATABASE\`;
		CREATE USER IF NOT EXISTS '$ESC_MYSQL_USER'@'%' IDENTIFIED BY '$ESC_DB_PASSWORD';
		GRANT ALL PRIVILEGES ON \`$MYSQL_DATABASE\`.* TO '$ESC_MYSQL_USER'@'%';
		ALTER USER 'root'@'localhost' IDENTIFIED BY '$ESC_DB_ROOT_PASSWORD';
		FLUSH PRIVILEGES;
	SQL

	mysqladmin \
		--protocol=socket \
		--socket="$SOCKET_PATH" \
		-uroot \
		-p"$DB_ROOT_PASSWORD" \
		shutdown

	trap - INT TERM EXIT
	TEMP_PID=""

	log "MariaDB initialization complete"
else
	log "Existing MariaDB data directory found, skipping initialization"
fi

log "Starting MariaDB"

exec mariadbd \
	--user=mysql \
	--datadir="$DATA_DIR"


else
	echo "Initializing MariaDB database..."

	# Create a temporary file to hold our SQL commands.
	# Using 'mktemp' is safer than just creating a file with a fixed name.
	init=`mktemp`
	if [ ! -f "$init" ]; then
		return 1
	fi

	# Write all our SQL setup commands into the temporary file.
	# This is safer and more reliable than piping to the mysql client.
	cat <<-EOF > $init
		-- This command ensures the grant tables are reloaded.
		FLUSH PRIVILEGES;

		-- Set the password for the root user.
		ALTER USER 'root'@'localhost' IDENTIFIED BY '$DB_ROOT_PASSWORD';

		-- Create the main database for WordPress.
		CREATE DATABASE IF NOT EXISTS \`$DB_NAME\`;

		-- Create a dedicated user for WordPress to connect with.
		CREATE USER IF NOT EXISTS '$DB_USER'@'%' IDENTIFIED BY '$DB_USER_PASSWORD';

		-- Grant that user full permissions on the WordPress database only.
		GRANT ALL PRIVILEGES ON \`$DB_NAME\`.* TO '$DB_USER'@'%';

		-- Apply all the privilege changes.
		FLUSH PRIVILEGES;
	EOF

	# This is the key command. 'mariadbd --bootstrap' runs the server
	# just long enough to execute the SQL from the file, then it exits.
	# This initializes the database data directory ($DB_VOLUME: /var/lib/mysql) correctly.
	mariadbd --bootstrap < $init

	# The bootstrap process creates files owned by root. We must change ownership
	# to the 'mysql' user, which is what the final server process runs as.
	echo "Setting correct file permissions..."
	chown -R mysql:mysql $DB_VOLUME

	# Clean up the temporary file.
	rm -f $init

	echo "MariaDB database and user setup complete."
fi
