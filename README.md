# WordPress у Docker Compose — РГР з дисципліни «Операційні системи»

**Виконала:** Іванів Ангеліна, група ПП-25, НУ «Львівська політехніка»  
**Прийняла:** Нестор Н. І.

Багатоконтейнерна інсталяція WordPress: база даних, WordPress (PHP-FPM) і вебсервер Nginx
з самопідписаним SSL-сертифікатом для локального домену `anhelina-ivaniv.local`.

## Архітектура

| Сервіс | Образ | Призначення |
|---|---|---|
| `db-ivaniv` | `mysql:8.0` (для 64-біт) / власний MariaDB 10.3 (`db-i386`, для 32-біт) | база даних |
| `wordpress-ivaniv` | `wordpress:5.1.1-fpm-alpine` | WordPress + PHP-FPM, порт 9000 |
| `webserver-ivaniv` | `nginx:1.15.12-alpine` | вебсервер, порти 80 → 443 (HTTPS) |

Мережа `app-network` (bridge), томи `wordpress` і `dbdata`.

## Файли

- `docker-compose.yml` — конфігурація згідно з методичними вказівками (64-розрядні системи, Docker Desktop);
- `docker-compose.i386.yml` — варіант для 32-розрядної Ubuntu 16.04 і docker-compose 1.8 (MariaDB замість MySQL 8.0);
- `nginx-conf/nginx.conf` — конфігурація Nginx (перенаправлення HTTP→HTTPS, SSL, FastCGI до PHP-FPM);
- `db-i386/` — Dockerfile і скрипт ініціалізації образу MariaDB для i386;
- `.env.example` — приклад змінних середовища (справжній `.env` не викладається, див. `.gitignore`);
- `docs/` — звіт РГР (PDF), скрипт виконання `rgr.sh`, HTML власної сторінки WordPress.

## Запуск

```bash
# 1. Домен
echo "127.0.0.1 anhelina-ivaniv.local www.anhelina-ivaniv.local" | sudo tee -a /etc/hosts
# 2. Змінні середовища
cp .env.example .env    # і задати власні паролі
# 3. SSL-сертифікат
cd nginx-conf/certs
openssl genrsa -out anhelina-ivaniv.key 2048
openssl req -new -x509 -key anhelina-ivaniv.key -out anhelina-ivaniv.crt -days 365 -subj "/CN=anhelina-ivaniv.local"
cd ../..
# 4. Контейнери
docker compose up -d                                   # 64-біт (Docker Desktop / Docker Engine)
# або: docker-compose -f docker-compose.i386.yml up -d --build   (32-біт Ubuntu)
```

Після запуску відкрити `https://anhelina-ivaniv.local` і завершити встановлення WordPress.
