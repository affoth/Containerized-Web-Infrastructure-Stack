
# Developer Documentation

## Overview
This document explains how to set up, build, and operate the Inception stack from scratch. It assumes a Linux host with Docker and Docker Compose installed.

## Prerequisites
- Docker Engine and Docker Compose
- GNU Make
- Write access to /home/yourlogin/data
- Local DNS or /etc/hosts entry for yourlogin.42.fr

## Repository Layout
- Makefile at repository root
- srcs/docker-compose.yml for service definitions
- srcs/.env for non-sensitive configuration
- secrets/ for credentials (not committed)
- srcs/requirements/* for Dockerfiles, config, and init scripts

## Setup From Scratch
1. Clone the repository.
2. Create srcs/.env from srcs/.env.example and set:
	- DOMAIN_NAME=yourlogin.42.fr
	- DATA_PATH=/home/yourlogin/data
	- DB, DB_USER, and WordPress variables
3. Create credentials in secrets or run create_secrets.sh to generate:
	- db_password.txt
	- db_root_password.txt
	- wp_admin_password.txt
	- wp_user_password.txt
4. Ensure /home/yourlogin/data exists and is writable.
5. Add a hosts entry if needed:
	- 127.0.0.1 yourlogin.42.fr

## Build and Launch
Build images:
```sh
make build
```

Launch the stack:
```sh
make up
```

Stop the stack:
```sh
make down
```

## Operations and Management
List containers:
```sh
make ps
```

Tail logs:
```sh
make logs
```

Remove containers, images, and volumes:
```sh
make fclean
```

Inspect volumes and network:
```sh
docker volume ls
docker volume inspect mariadb_data
docker volume inspect wordpress_data
docker network ls
```

## Data Persistence
Persistent data is stored on the host under:
- /home/yourlogin/data/mariadb
- /home/yourlogin/data/wordpress

Removing volumes with make fclean deletes these directories.

## Troubleshooting
- HTTPS warning in browser: expected for a self-signed certificate.
- WordPress shows install page after restart: verify volumes, database availability, and .env values.
- MariaDB not reachable: check mariadb logs and ensure port 3306 is open inside the network.
- Permission errors on /home/yourlogin/data: confirm ownership and write access on the host.

## Development Notes
- Do not commit secrets or srcs/.env.
- If credentials change, update the secret files and restart the stack.
- Avoid exposing ports other than 443 on NGINX.
