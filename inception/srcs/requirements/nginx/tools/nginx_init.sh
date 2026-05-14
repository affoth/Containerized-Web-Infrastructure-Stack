#!/bin/sh -eu

CERT_FILE="/etc/nginx/ssl/inception.crt"
KEY_FILE="/etc/nginx/ssl/inception.key"

if [ -z "${DOMAIN_NAME:-}" ]; then
	echo "DOMAIN_NAME is not set" >&2
	exit 1
fi

sed -i "s/__DOMAIN_NAME__/${DOMAIN_NAME}/g" /etc/nginx/nginx.conf


#check if files exist
#Create a self-signed certificate -x509, not a request
#ITU-T standart 509
if [ ! -f "$CERT_FILE" ] || [ ! -f "$KEY_FILE" ]; then
	openssl req -x509 -nodes -days 365 \
		-newkey rsa:2048 \
		-keyout "$KEY_FILE" \
		-out "$CERT_FILE" \
		-subj "/CN=${DOMAIN_NAME}"
fi

nginx -t

exec "$@"
