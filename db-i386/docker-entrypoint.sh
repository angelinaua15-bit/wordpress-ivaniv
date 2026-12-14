#!/bin/sh
# Creates the database and user from MYSQL_* variables on first start, then runs MariaDB
set -e
chown -R mysql:mysql /var/lib/mysql /run/mysqld
if [ ! -d /var/lib/mysql/mysql ]; then
  echo "[db] Initializing MariaDB data directory..."
  mysql_install_db --user=mysql --ldata=/var/lib/mysql > /dev/null
  cat > /tmp/init.sql <<SQL
USE mysql;
FLUSH PRIVILEGES;
DELETE FROM mysql.user WHERE User='';
DROP DATABASE IF EXISTS test;
SET PASSWORD FOR 'root'@'localhost' = PASSWORD('${MYSQL_ROOT_PASSWORD}');
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
FLUSH PRIVILEGES;
SQL
  /usr/bin/mysqld --user=mysql --bootstrap --verbose=0 --skip-name-resolve --skip-networking=0 < /tmp/init.sql
  rm -f /tmp/init.sql
  echo "[db] Database '${MYSQL_DATABASE}' and user '${MYSQL_USER}' created"
fi
exec /usr/bin/mysqld --user=mysql --console --skip-name-resolve --skip-networking=0 --bind-address=0.0.0.0
