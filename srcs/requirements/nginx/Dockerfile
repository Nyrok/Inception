# Debian 12 "bookworm": penultimate stable release (current stable is 13 "trixie").
FROM debian:bookworm

RUN apt-get update && apt-get install -y --no-install-recommends nginx openssl \
    && rm -rf /var/lib/apt/lists/*

COPY conf/nginx.conf /etc/nginx/conf.d/default.conf.template
COPY tools/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN rm -rf /etc/nginx/sites-enabled/default /var/www/html/* && chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 443

ENTRYPOINT ["entrypoint.sh"]
CMD ["nginx", "-g", "daemon off;"]
