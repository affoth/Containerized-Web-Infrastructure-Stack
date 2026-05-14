*This project has been created as part of the 42 curriculum by yourlogin.*

# Inception

## Description
Inception is a small infrastructure stack built with Docker Compose. It provides a TLS-terminated NGINX reverse proxy, a WordPress site running on PHP-FPM, and a MariaDB database. All images are built from custom Dockerfiles and data persists on the host.

## Project Description
This project uses Docker to isolate services and define a reproducible environment with clear boundaries between web, application, and data layers. The stack is composed of:
- NGINX with TLS 1.2/1.3 termination
- WordPress with PHP-FPM (no NGINX inside)
- MariaDB (no NGINX inside)

Sources included in this repository:
- Dockerfiles and init scripts in srcs/requirements/*
- Service configuration files in srcs/requirements/*/conf
- Compose definition in srcs/docker-compose.yml

Main design choices:
- Separate containers per service with a dedicated Docker network
- Secrets stored in local files and injected via Docker secrets
- Persistent data stored under /home/yourlogin/data

### Virtual Machines vs Docker
Virtual machines emulate hardware and run a full guest OS, which is heavier but offers stronger isolation. Docker shares the host kernel and focuses on process isolation, which makes containers lighter and faster to start. For this project, Docker is better suited for composing and iterating on services quickly.

### Secrets vs Environment Variables
Environment variables are convenient for non-sensitive configuration but can leak via process listings or logs. Docker secrets keep credentials out of images and env, and are mounted as files at runtime. This project stores passwords in secrets and keeps non-sensitive settings in .env.

### Docker Network vs Host Network
The default bridge network isolates containers and allows name-based service discovery. Host networking exposes services directly on the host and removes isolation. This project uses a dedicated bridge network to keep services private and only exposes NGINX on port 443.

### Docker Volumes vs Bind Mounts
Volumes are managed by Docker and are portable across environments. Bind mounts map arbitrary host paths into containers and can couple the stack to a specific host layout. This project uses named volumes that store data under /home/yourlogin/data to keep persistence explicit and controlled.

## Instructions
Prerequisites:
- Docker Engine and Docker Compose
- GNU Make
- A local DNS or /etc/hosts entry for yourlogin.42.fr

Setup:
1. Copy srcs/.env.example to srcs/.env and fill in values.
2. Create secrets files in secrets/:
	- db_password.txt
	- db_root_password.txt
	- wp_admin_password.txt
	- wp_user_password.txt
3. Ensure DATA_PATH=/home/yourlogin/data exists and is writable.
4. Map yourlogin.42.fr to your local IP in /etc/hosts if needed.

Run:
```sh
make up
```

Stop:
```sh
make down
```

Clean all containers, images, and data:
```sh
make fclean
```

## Resources
- Docker docs: https://docs.docker.com/
- Docker Compose docs: https://docs.docker.com/compose/
- NGINX TLS docs: https://nginx.org/en/docs/http/ngx_http_ssl_module.html
- WordPress CLI: https://developer.wordpress.org/cli/commands/
- MariaDB docs: https://mariadb.com/kb/en/documentation/

AI usage:
- Used to review the evaluation checklist against the repository layout and configuration.
- Used to draft documentation structure and wording, then manually verified and adjusted.
