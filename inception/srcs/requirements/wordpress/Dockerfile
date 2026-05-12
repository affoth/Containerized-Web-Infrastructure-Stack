FROM debian:bookworm

# ca-certificates: lets curl verify HTTPS certificates.
# curl: downloads WP-CLI during the image build.
# php-cli: provides the "php" command required by WP-CLI.
# php-fpm: runs WordPress PHP code for NGINX.
# php-mysql: lets WordPress connect to MariaDB.
# netcat-traditional: lets wp_init.sh wait until MariaDB port 3306 is open.
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    php-cli \
    php-fpm \
    php-mysql \
    netcat-traditional \
    && rm -rf /var/lib/apt/lists/*

#Download the file from URL, follow redirects if needed, and save it as /usr/local/bin/wp.
RUN curl -L -o /usr/local/bin/wp \
    https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    && chmod +x /usr/local/bin/wp

RUN mkdir -p /var/www/html /run/php

COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf
COPY tools/wp_init.sh /usr/local/bin/wp_init.sh

RUN chmod +x /usr/local/bin/wp_init.sh \
    && chown -R www-data:www-data /var/www/html

WORKDIR /var/www/html

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/wp_init.sh"]

# -F stay in foreground for Docker
CMD ["php-fpm8.2", "-F"]


