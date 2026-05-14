
# User Documentation

## Services Provided
- NGINX reverse proxy with TLS 1.2/1.3 on port 443
- WordPress site served by PHP-FPM
- MariaDB database (internal only)

## Start and Stop
Start the stack:
```sh
make up
```

Stop the stack:
```sh
make down
```

## Access the Website and Admin Panel
- Site URL: https://yourlogin.42.fr
- Admin panel: https://yourlogin.42.fr/wp-admin

If your browser warns about the certificate, accept the self-signed certificate to proceed.

## Credentials Location and Management
- Credentials are stored in local secret files under secrets/:
	- db_password.txt
	- db_root_password.txt
	- wp_admin_password.txt
	- wp_user_password.txt
- Non-sensitive settings are in srcs/.env.
- If you change a secret, restart the stack with make down and make up.

## Check Services Are Running
Shows compose service status using the Makefile wrapper.
```sh
make ps
```

Checks HTTPS reachability and confirms the TLS endpoint responds.
```sh
curl -k https://yourlogin.42.fr
```

## Useful Commands (Debug and Evaluation)
Show compose status and logs:
The first command lists container state; the second tails recent logs for all services.
```sh
docker compose -f srcs/docker-compose.yml --env-file srcs/.env ps
docker compose -f srcs/docker-compose.yml --env-file srcs/.env logs -f --tail=200
```

List containers and images:
Use these to confirm containers exist and images were built locally.
```sh
docker ps -a
docker images
```

Inspect volumes and data location:
Validates named volumes exist and map into /home/yourlogin/data.
```sh
docker volume ls
docker volume inspect mariadb_data
docker volume inspect wordpress_data
ls -la /home/yourlogin/data
```

Inspect the network and attached containers:
Checks the custom Docker network and which containers are attached.
```sh
docker network ls
docker network inspect inception_net
```

Check HTTPS-only behavior and TLS version:
HTTP should fail while TLS 1.2 succeeds.
```sh
curl -I http://yourlogin.42.fr
openssl s_client -connect yourlogin.42.fr:443 -tls1_2
```

Enter containers for quick checks:
Opens an interactive MariaDB session, verifies WordPress install, and tests NGINX config.
```sh
docker exec -it mariadb mariadb -uroot -p
docker exec -it wordpress wp --allow-root core is-installed
docker exec -it nginx nginx -t
```

## Service-Specific Commands
NGINX checks:
Shows full runtime config, validates certificate files, and prints cert details.
```sh
docker exec -it nginx nginx -T
docker exec -it nginx ls -la /etc/nginx/ssl
docker exec -it nginx openssl x509 -in /etc/nginx/ssl/inception.crt -noout -text
curl -vk https://yourlogin.42.fr
```

MariaDB checks:
Checks server status, confirms the database and users exist, and inspects data files.
```sh
docker exec -it mariadb mariadb-admin -uroot -p status
docker exec -it mariadb mariadb -uroot -p -e "SHOW DATABASES;"
docker exec -it mariadb mariadb -uroot -p -e "SELECT User,Host FROM mysql.user;"
docker exec -it mariadb ls -la /var/lib/mysql
```

WordPress checks:
Verifies the core version, users, plugins, posts, and site URL.
```sh
docker exec -it wordpress wp --allow-root core version
docker exec -it wordpress wp --allow-root user list
docker exec -it wordpress wp --allow-root plugin list
docker exec -it wordpress wp --allow-root post list
docker exec -it wordpress wp --allow-root option get home
```

Show the resolved compose configuration:
Prints the fully resolved compose file after env substitution.
```sh
docker compose -f srcs/docker-compose.yml --env-file srcs/.env config
```

Reset Docker state before evaluation (destructive):
Stops all containers and removes containers, images, volumes, and networks.
```sh
docker stop $(docker ps -qa); docker rm $(docker ps -qa); docker rmi -f $(docker images -qa); docker volume rm $(docker volume ls -q); docker network rm $(docker network ls -q) 2>/dev/null
```

## Common Issues
- Site not reachable: confirm /etc/hosts entry and that make up completed.
- WordPress install page appears: contact the admin or restart the stack to ensure database initialization completed.
- Slow startup: MariaDB initialization can take a short time on first run.
