#!/bin/sh -eu

#-e exit immediately if a command fails
#-u treat unset variables as errors.

DATA_DIR="/var/lib/mysql"
RUNTIME_DIR="/run/mysqld"
DB_PASSWORD="$(tr -d '\r\n' < /run/secrets/db_password)"
DB_ROOT_PASSWORD="$(tr -d '\r\n' < /run/secrets/db_root_password)"

#check if vars exist, easier debugging
if [ -z "$DB_PASSWORD" ]; then
	echo "db_password secret is empty" >&2
	exit 1
fi

if [ -z "$DB_ROOT_PASSWORD" ]; then
	echo "db_root_password secret is empty" >&2
	exit 1
fi

if [ -z "${MYSQL_DATABASE:-}" ]; then
	echo "MYSQL_DATABASE is not set" >&2
	exit 1
fi

if [ -z "${MYSQL_USER:-}" ]; then
	echo "MYSQL_USER is not set" >&2
	exit 1
fi

# for temp db files
mkdir -p "$RUNTIME_DIR"
chown -R mysql:mysql "$RUNTIME_DIR"

# Ensure data dir is writable by mysql
mkdir -p "$DATA_DIR"
chown -R mysql:mysql "$DATA_DIR"

# check if db allready exists
if [ ! -d "$DATA_DIR/mysql" ]; then

	echo "init database"

#init db
	mariadb-install-db \
	 --user=mysql \
	 --datadir="$DATA_DIR" \
	 #>/dev/null

#Reload privileges.
#Set the MariaDB root password.
#Create the WordPress database.
#Create a WordPress database user.
#Allow that user to manage only the WordPress database.
#Reload privileges again.

	mariadbd \
	--user=mysql \
	--datadir="$DATA_DIR" \
	--bootstrap <<-SQL
		FLUSH PRIVILEGES;
		ALTER USER 'root'@'localhost' IDENTIFIED BY '$DB_ROOT_PASSWORD';
		CREATE DATABASE IF NOT EXISTS \`$MYSQL_DATABASE\`;
		CREATE USER IF NOT EXISTS '$MYSQL_USER'@'%' IDENTIFIED BY '$DB_PASSWORD';
		GRANT ALL PRIVILEGES ON \`$MYSQL_DATABASE\`.* TO '$MYSQL_USER'@'%';
		FLUSH PRIVILEGES;
SQL

fi

exec "$@"

