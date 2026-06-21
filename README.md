# Containerized Web Infrastructure Stack

*42 curriculum project: Inception*

Three-container web infrastructure stack featuring NGINX, WordPress/PHP-FPM, and MariaDB. Built from custom Debian-based Docker images and orchestrated with Docker Compose, emphasizing secure secret management, HTTPS-only communication, and reliable service initialization.

![Docker](https://img.shields.io/badge/Docker-2496ED?logo=docker\&logoColor=white)
![Nginx](https://img.shields.io/badge/Nginx-009639?logo=nginx\&logoColor=white)
![MariaDB](https://img.shields.io/badge/MariaDB-003545?logo=mariadb\&logoColor=white)

---

## What This Project Demonstrates

* Building custom Docker images from minimal Linux base images
* Designing and orchestrating multi-container application architectures
* Managing credentials securely using Docker Secrets
* Automating infrastructure provisioning and service initialization
* Implementing HTTPS-enabled reverse proxy infrastructure
* Applying container networking and persistent storage concepts

---

## Overview

This project implements a containerized web infrastructure stack composed of NGINX, WordPress/PHP-FPM, and MariaDB.

All services are built from custom Dockerfiles based on Debian Bookworm images and orchestrated through Docker Compose. The stack demonstrates secure credential management using Docker Secrets, HTTPS termination with NGINX, persistent storage through bind-mounted volumes, and reliable service startup through idempotent initialization scripts and readiness checks.

Developed as part of the 42 School Inception project.

---

## Technical Highlights

* **Built without official application images** — NGINX, WordPress, and MariaDB are assembled from minimal Debian base images, providing full control over dependencies and configuration.
* **Secure credential management with Docker Secrets** — passwords are injected as runtime-mounted files and never stored in environment variables, image layers, or source control.
* **Idempotent service initialization** — startup scripts safely handle first-time setup, restarts, and container recreation without reinitializing existing data.
* **Reliable service orchestration** — readiness checks ensure dependent services are available before application startup, preventing race conditions during deployment.
* **HTTPS-only architecture** — NGINX serves as a TLS-terminating reverse proxy and exposes a single secure entry point to the stack.
* **Persistent host-backed storage** — WordPress and MariaDB data are stored on bind-mounted volumes, simplifying backups and data inspection.
* **Network isolation by design** — services communicate through a dedicated Docker network while only NGINX is exposed externally.

---

## Architecture

```mermaid
graph LR
    Browser -->|HTTPS :443| nginx
    nginx -->|FastCGI :9000| wordpress
    wordpress -->|MySQL :3306| mariadb
    nginx -. shared volume .-> wp_data[(wordpress_data)]
    wordpress -. volume .-> wp_data
    mariadb -. volume .-> db_data[(mariadb_data)]
```

### Request Flow

```text
Browser
  → NGINX :443 (TLS termination)
    → WordPress/PHP-FPM :9000
      → MariaDB :3306
```

NGINX and WordPress share a persistent volume, allowing NGINX to serve static assets directly while forwarding PHP requests to PHP-FPM. MariaDB stores all application data in a separate persistent volume.

---

## Tech Stack

| Layer              | Technology      |
| ------------------ | --------------- |
| Reverse Proxy      | NGINX           |
| Application Server | PHP-FPM 8.2     |
| CMS                | WordPress       |
| Database           | MariaDB         |
| Containerization   | Docker          |
| Orchestration      | Docker Compose  |
| Build Automation   | GNU Make        |
| Credentials        | Docker Secrets  |
| Operating System   | Debian Bookworm |
| Scripting          | POSIX Shell     |

---

## Skills Demonstrated

* Docker & Docker Compose
* Linux Systems Administration
* Container Networking
* Reverse Proxy Configuration (NGINX)
* TLS / HTTPS Configuration
* MariaDB Administration
* Secret Management
* Shell Scripting (POSIX sh)
* Infrastructure Automation
* Service Orchestration
* Persistent Storage Management
* WordPress Deployment Automation

---

## Getting Started

### Prerequisites

* Docker Engine
* Docker Compose
* GNU Make
* A domain entry in `/etc/hosts` pointing to `127.0.0.1`

Example:

```sh
127.0.0.1 yourlogin.42.fr
```

### Setup

1. Copy the environment template:

```sh
cp srcs/.env.example srcs/.env
```

2. Configure your environment variables:

```sh
# edit DOMAIN_NAME, DATA_PATH, and other values
```

3. Generate Docker secrets:

```sh
./create_secrets.sh
```

Alternatively, create the following files manually inside `secrets/`:

```text
db_password.txt
db_root_password.txt
wp_admin_password.txt
wp_user_password.txt
```

4. Start the stack:

```sh
make up
```

5. Open:

```text
https://<DOMAIN_NAME>
```

Your browser will display a warning because the project uses a self-signed certificate.

---

## Makefile Commands

| Command        | Description                                         |
| -------------- | --------------------------------------------------- |
| `make up`      | Build and start all services                        |
| `make down`    | Stop all containers                                 |
| `make restart` | Restart the stack                                   |
| `make logs`    | View container logs                                 |
| `make ps`      | Show container status                               |
| `make clean`   | Remove containers and orphans                       |
| `make fclean`  | Full reset including images, volumes, and host data |

---

## Security Features

* Docker Secrets for credential management
* HTTPS-only access
* TLS 1.2 / TLS 1.3 support
* Isolated internal container network
* Single exposed entry point (NGINX)
* Non-persistent secrets excluded from version control

---

## Status & Limitations

* Educational project from the 42 curriculum
* Intended for local development and learning purposes
* Self-signed TLS certificate (browser warning expected)
* No automated tests or CI/CD pipeline
* No production deployment configuration
* Package versions follow Debian Bookworm repositories

---

## Repository Structure

```text
.
├── Makefile
├── create_secrets.sh
├── secrets/
└── srcs/
    ├── docker-compose.yml
    ├── .env.example
    └── requirements/
        ├── nginx/
        ├── wordpress/
        └── mariadb/
```

---

## Key Technologies

Docker • Docker Compose • NGINX • TLS • HTTPS • WordPress • PHP-FPM • MariaDB • Debian • Shell Scripting • Docker Secrets • Linux • Reverse Proxy • Infrastructure as Code • Container Networking
