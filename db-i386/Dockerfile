# MariaDB 10.3 for 32-bit (i386) hosts: official mysql:8.0 image exists only for 64-bit
FROM alpine:3.9
RUN apk add --no-cache mariadb mariadb-client \
 && mkdir -p /run/mysqld \
 && chown -R mysql:mysql /run/mysqld /var/lib/mysql
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
VOLUME /var/lib/mysql
EXPOSE 3306
ENTRYPOINT ["sh", "/usr/local/bin/docker-entrypoint.sh"]
