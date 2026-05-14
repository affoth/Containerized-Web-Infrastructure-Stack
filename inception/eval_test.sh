#!/usr/bin/env bash

set -u

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC_DIR="$ROOT_DIR/srcs"
COMPOSE_FILE="$SRC_DIR/docker-compose.yml"
ENV_FILE="$SRC_DIR/.env"
SECRETS_DIR="$ROOT_DIR/secrets"

PASS_COUNT=0
WARN_COUNT=0
FAIL_COUNT=0

pass() {
	printf "PASS: %s\n" "$1"
	PASS_COUNT=$((PASS_COUNT + 1))
}

warn() {
	printf "WARN: %s\n" "$1"
	WARN_COUNT=$((WARN_COUNT + 1))
}

fail() {
	printf "FAIL: %s\n" "$1"
	FAIL_COUNT=$((FAIL_COUNT + 1))
}

section() {
	printf "\n== %s ==\n" "$1"
}

get_env() {
	local key="$1"
	if [ -f "$ENV_FILE" ]; then
		sed -n "s/^${key}=//p" "$ENV_FILE" | head -n 1 | tr -d '\r'
	fi
}

get_image_name() {
	local svc="$1"
	awk -v svc="$svc" '
		$0 ~ "^  "svc":" {in=1; next}
		in && $0 ~ "^[^ ]" {in=0}
		in && $1 == "image:" {print $2; exit}
	' "$COMPOSE_FILE"
}

section "Structure and docs"
[ -d "$SRC_DIR" ] && pass "srcs directory exists" || fail "srcs directory missing"
[ -f "$ROOT_DIR/Makefile" ] && pass "Makefile exists" || fail "Makefile missing"
[ -f "$COMPOSE_FILE" ] && pass "docker-compose.yml exists" || fail "docker-compose.yml missing"
[ -s "$ROOT_DIR/README.md" ] && pass "README.md exists" || fail "README.md missing or empty"
[ -s "$ROOT_DIR/DEV_DOC.md" ] && pass "DEV_DOC.md exists" || fail "DEV_DOC.md missing or empty"
[ -s "$ROOT_DIR/USER_DOC.md" ] && pass "USER_DOC.md exists" || fail "USER_DOC.md missing or empty"

README_FIRST_LINE="$(head -n 1 "$ROOT_DIR/README.md" 2>/dev/null | tr -d '\r')"
if printf "%s" "$README_FIRST_LINE" | grep -qE '^\*This project has been created as part of the 42 curriculum by .+\.\*$'; then
	pass "README first line matches required statement"
else
	fail "README first line missing required italicized statement"
fi

section "Compose file checks"
if grep -qE '^\s*network:\s*host' "$COMPOSE_FILE"; then
	fail "network: host found in docker-compose.yml"
else
	pass "network: host not present"
fi

if grep -qE '^\s*links:' "$COMPOSE_FILE"; then
	fail "links: found in docker-compose.yml"
else
	pass "links: not present"
fi

if grep -qE '^\s*networks:' "$COMPOSE_FILE"; then
	pass "networks section present"
else
	fail "networks section missing"
fi

for svc in mariadb wordpress nginx; do
	img_name="$(get_image_name "$svc")"
	if [ -z "$img_name" ]; then
		fail "image name missing for service $svc"
	elif [ "$img_name" = "$svc" ]; then
		pass "image name matches service $svc"
	else
		fail "image name for $svc is '$img_name' (should be '$svc')"
	fi

done

section "Dockerfile checks"
for svc in mariadb wordpress nginx; do
	dockerfile="$SRC_DIR/requirements/$svc/Dockerfile"
	if [ ! -f "$dockerfile" ]; then
		fail "Dockerfile missing for $svc"
		continue
	fi
	from_line="$(awk 'toupper($1)=="FROM" {print $2; exit}' "$dockerfile")"
	if printf "%s" "$from_line" | grep -qi ':latest'; then
		fail "Dockerfile for $svc uses latest tag"
	elif printf "%s" "$from_line" | grep -qiE '^(debian|alpine):'; then
		pass "Dockerfile for $svc uses a Debian/Alpine base"
	else
		fail "Dockerfile for $svc does not use Debian/Alpine base"
	fi

done

if grep -R -nE 'tail -f|sleep infinity|while true|/dev/null' "$SRC_DIR/requirements" >/dev/null 2>&1; then
	fail "Potential forbidden infinite loop command found in requirements scripts"
else
	pass "No obvious infinite loop commands found"
fi

if grep -R -n -- '--link' "$ROOT_DIR" >/dev/null 2>&1; then
	fail "--link found in repository"
else
	pass "--link not found"
fi

section "Env and secrets"
DOMAIN_NAME="$(get_env DOMAIN_NAME)"
DATA_PATH="$(get_env DATA_PATH)"
DB_NAME="$(get_env DB)"
DB_USER="$(get_env DB_USER)"

if [ -n "$DOMAIN_NAME" ]; then
	pass "DOMAIN_NAME set in .env"
else
	fail "DOMAIN_NAME missing in .env"
fi

if [ -n "$DATA_PATH" ]; then
	pass "DATA_PATH set in .env"
else
	fail "DATA_PATH missing in .env"
fi

if [ -n "$DATA_PATH" ] && printf "%s" "$DATA_PATH" | grep -qE '^/home/[^/]+/data$'; then
	pass "DATA_PATH matches /home/login/data pattern"
else
	fail "DATA_PATH should be /home/login/data"
fi

if [ -n "$DB_NAME" ] && [ -n "$DB_USER" ]; then
	pass "DB and DB_USER set in .env"
else
	fail "DB or DB_USER missing in .env"
fi

for secret in db_password.txt db_root_password.txt wp_admin_password.txt wp_user_password.txt; do
	if [ -s "$SECRETS_DIR/$secret" ]; then
		pass "secret $secret present"
	else
		fail "secret $secret missing or empty"
	fi

done

section "Docker runtime checks"
if ! command -v docker >/dev/null 2>&1; then
	warn "docker command not found, skipping runtime checks"
else
	if ! docker info >/dev/null 2>&1; then
		warn "docker daemon not reachable, skipping runtime checks"
	else
		for c in mariadb wordpress nginx; do
			if docker ps --format '{{.Names}}' | grep -qx "$c"; then
				pass "container $c is running"
			else
				warn "container $c is not running"
			fi
		done

		if docker network inspect inception_net >/dev/null 2>&1; then
			pass "network inception_net exists"
		else
			fail "network inception_net missing"
		fi

		mariadb_device="$(docker volume inspect mariadb_data --format '{{.Options.device}}' 2>/dev/null || true)"
		wordpress_device="$(docker volume inspect wordpress_data --format '{{.Options.device}}' 2>/dev/null || true)"
		if [ -n "$mariadb_device" ]; then
			pass "mariadb_data volume exists"
		else
			fail "mariadb_data volume missing"
		fi
		if [ -n "$wordpress_device" ]; then
			pass "wordpress_data volume exists"
		else
			fail "wordpress_data volume missing"
		fi

		if [ -n "$DATA_PATH" ] && [ -n "$mariadb_device" ] && [ "$mariadb_device" = "$DATA_PATH/mariadb" ]; then
			pass "mariadb_data mapped under DATA_PATH"
		else
			warn "mariadb_data path is '$mariadb_device' (expected '$DATA_PATH/mariadb')"
		fi
		if [ -n "$DATA_PATH" ] && [ -n "$wordpress_device" ] && [ "$wordpress_device" = "$DATA_PATH/wordpress" ]; then
			pass "wordpress_data mapped under DATA_PATH"
		else
			warn "wordpress_data path is '$wordpress_device' (expected '$DATA_PATH/wordpress')"
		fi

		if [ -n "$DOMAIN_NAME" ] && getent hosts "$DOMAIN_NAME" >/dev/null 2>&1; then
			http_code="$(curl -s -o /dev/null -w '%{http_code}' "http://$DOMAIN_NAME" || true)"
			https_code="$(curl -k -s -o /dev/null -w '%{http_code}' "https://$DOMAIN_NAME" || true)"
			if [ "$http_code" = "000" ]; then
				pass "HTTP not reachable (expected)"
			else
				warn "HTTP returned $http_code (should not be accessible)"
			fi
			if [ "$https_code" != "000" ]; then
				pass "HTTPS reachable"
			else
				fail "HTTPS not reachable"
			fi

			tls_line="$(echo | openssl s_client -connect "$DOMAIN_NAME:443" -servername "$DOMAIN_NAME" -tls1_2 2>/dev/null | grep -m1 'Protocol' || true)"
			if printf "%s" "$tls_line" | grep -q 'TLSv1.2'; then
				pass "TLS 1.2 handshake succeeded"
			else
				warn "TLS 1.2 handshake check failed"
			fi
		else
			warn "DOMAIN_NAME does not resolve locally, skipping HTTP/TLS checks"
		fi

		if docker ps --format '{{.Names}}' | grep -qx wordpress; then
			if docker exec wordpress wp --allow-root core is-installed >/dev/null 2>&1; then
				pass "WordPress is installed"
			else
				fail "WordPress is not installed"
			fi

			admin_csv="$(docker exec wordpress wp --allow-root user list --role=administrator --fields=user_login --format=csv 2>/dev/null || true)"
			if [ -n "$admin_csv" ]; then
				admin_names="$(printf "%s" "$admin_csv" | tail -n +2 | tr -d '\r')"
				if printf "%s" "$admin_names" | grep -qi 'admin'; then
					fail "Admin username contains 'admin'"
				else
					pass "Admin username does not contain 'admin'"
				fi
			else
				warn "Unable to read WordPress admin users"
			fi
		else
			warn "WordPress container not running, skipping WP checks"
		fi

		if docker ps --format '{{.Names}}' | grep -qx mariadb && [ -s "$SECRETS_DIR/db_root_password.txt" ]; then
			DB_ROOT_PASS="$(tr -d '\r\n' < "$SECRETS_DIR/db_root_password.txt")"
			if [ -n "$DB_ROOT_PASS" ]; then
				if docker exec -e MYSQL_PWD="$DB_ROOT_PASS" mariadb mariadb -uroot -e "SHOW DATABASES;" >/dev/null 2>&1; then
					pass "MariaDB is reachable with root credentials"
					if [ -n "$DB_NAME" ]; then
						if docker exec -e MYSQL_PWD="$DB_ROOT_PASS" mariadb mariadb -uroot -e "SHOW DATABASES LIKE '$DB_NAME';" | grep -q "$DB_NAME"; then
							pass "Database '$DB_NAME' exists"
						else
							fail "Database '$DB_NAME' not found"
						fi
					else
						warn "DB name not set, skipping DB existence check"
					fi
				else
					fail "MariaDB root login failed"
				fi
			else
				warn "db_root_password.txt empty, skipping MariaDB checks"
			fi
		else
			warn "MariaDB container not running or missing root secret, skipping DB checks"
		fi
	fi
fi

section "Summary"
printf "PASS: %d, WARN: %d, FAIL: %d\n" "$PASS_COUNT" "$WARN_COUNT" "$FAIL_COUNT"

if [ "$FAIL_COUNT" -gt 0 ]; then
	exit 1
fi
