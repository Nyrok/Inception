#!/bin/sh
set -e

# Self-signed certificate, generated once at first start.
if [ ! -f /etc/nginx/ssl/inception.crt ]; then
    mkdir -p /etc/nginx/ssl
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout /etc/nginx/ssl/inception.key \
        -out /etc/nginx/ssl/inception.crt \
        -subj "/C=FR/ST=Paris/L=Paris/O=42/CN=${DOMAIN_NAME}" >/dev/null 2>&1
fi

# Inject domain name into the server block.
sed "s/\${DOMAIN_NAME}/${DOMAIN_NAME}/g" \
    /etc/nginx/conf.d/default.conf.template > /etc/nginx/conf.d/default.conf

exec "$@"
