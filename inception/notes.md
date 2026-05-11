    env_file:
      - .env

          environment:
      MYSQL_DATABASE: ${MYSQL_DATABASE}
      MYSQL_USER: ${MYSQL_USER}
      MYSQL_PASSWORD_FILE: /run/secrets/db_password
      MYSQL_ROOT_PASSWORD_FILE: /run/secrets/db_root_password


healthcheck?

makefile? mkdir -p /home/yourlogin/data/mariadb
mkdir -p /home/yourlogin/data/wordpress