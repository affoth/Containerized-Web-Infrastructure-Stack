FROM debian:bookworm-slim

RUN apt-get update \
	&& apt-get install -y --no-install-recommends \
		nginx \
		openssl \
		ca-certificates \
	&& rm -rf /var/lib/apt/lists/*

RUN mkdir -p /etc/nginx/ssl /var/www/html /run/nginx

COPY conf/nginx.conf /etc/nginx/nginx.conf
COPY tools/setup-nginx.sh /usr/local/bin/setup-nginx.sh

RUN chmod +x /usr/local/bin/setup-nginx.sh

EXPOSE 443

ENTRYPOINT ["/usr/local/bin/setup-nginx.sh"]
CMD ["nginx", "-g", "daemon off;"]
