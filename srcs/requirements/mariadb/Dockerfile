FROM debian:bookworm

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        mariadb-server \
        mariadb-client \
#cleanup of cached .deb files and package index files
	&& apt-get clean \
    && rm -rf /var/lib/apt/lists/*

COPY conf/50-server.cnf /etc/mysql/mariadb.conf.d/50-server.cnf
COPY tools/init-mariadb.sh /usr/local/bin/init-mariadb.sh

RUN chmod 644 /etc/mysql/mariadb.conf.d/50-server.cnf \
    && chmod +x /usr/local/bin/init-mariadb.sh \
    && mkdir -p /run/mysqld /var/lib/mysql \
    && chown -R mysql:mysql /run/mysqld /var/lib/mysql

EXPOSE 3306

ENTRYPOINT ["init-mariadb.sh"]
CMD ["mariadbd", "--user=mysql"]
