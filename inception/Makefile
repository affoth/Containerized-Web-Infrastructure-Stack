SHELL := /bin/sh

COMPOSE := docker compose
COMPOSE_FILE := srcs/docker-compose.yml
ENV_FILE := srcs/.env
ENV_EXAMPLE := srcs/.env.example

COMPOSE_CMD := $(COMPOSE) -f $(COMPOSE_FILE) --env-file $(ENV_FILE)

.PHONY: all env data build up down restart logs ps clean fclean re

all: up

env:
	@if [ ! -f "$(ENV_FILE)" ]; then \
		if [ ! -f "$(ENV_EXAMPLE)" ]; then \
			echo "Missing $(ENV_EXAMPLE). Create $(ENV_FILE) manually." >&2; \
			exit 1; \
		fi; \
		cp "$(ENV_EXAMPLE)" "$(ENV_FILE)"; \
		echo "Created $(ENV_FILE) from $(ENV_EXAMPLE)"; \
	fi

data: env
	@DATA_PATH="$$(sed -n 's/^DATA_PATH=//p' "$(ENV_FILE)")"; \
	if [ -z "$$DATA_PATH" ]; then \
		echo "DATA_PATH is not set in $(ENV_FILE)" >&2; \
		exit 1; \
	fi; \
	mkdir -p "$$DATA_PATH/mariadb" "$$DATA_PATH/wordpress"

build: env
	@$(COMPOSE_CMD) build

up: env data
	@$(COMPOSE_CMD) up -d --build

down: env
	@$(COMPOSE_CMD) down

restart: down up

logs: env
	@$(COMPOSE_CMD) logs -f --tail=100

ps: env
	@$(COMPOSE_CMD) ps

clean: env
	@$(COMPOSE_CMD) down --remove-orphans

fclean: env
	@$(COMPOSE_CMD) down --rmi all -v --remove-orphans
	@DATA_PATH="$$(sed -n 's/^DATA_PATH=//p' "$(ENV_FILE)")"; \
	if [ -z "$$DATA_PATH" ]; then \
		echo "DATA_PATH is not set in $(ENV_FILE)" >&2; \
		exit 1; \
	fi; \
	rm -rf "$$DATA_PATH/mariadb" "$$DATA_PATH/wordpress"

re: fclean all
