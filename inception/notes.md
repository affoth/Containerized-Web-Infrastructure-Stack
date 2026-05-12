    env_file:
      - .env

          environment:
      DB: ${DB}
      DB_USER: ${DB_USER}
      DB_PASSWORD_FILE: /run/secrets/db_password
      DB_ROOT_PASSWORD_FILE: /run/secrets/db_root_password


healthcheck?

makefile? mkdir -p /home/yourlogin/data/mariadb
mkdir -p /home/yourlogin/data/wordpress

sudo mkdir -p /home/codespace/data/mariadb /home/codespace/data/wordpress
sudo chown -R "$USER":"$USER" /home/codespace/data
