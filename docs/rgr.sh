#!/bin/bash
# RGR - WordPress in Docker Compose (Ubuntu part). Run: sudo bash rgr.sh
U=${SUDO_USER:-angelina}; HM=/home/$U; SRC=$(dirname "$(readlink -f "$0")")
PRJ=$HM/wordpress-ivaniv; DOM=anhelina-ivaniv.local; CF=docker-compose.i386.yml
H(){ clear; echo -e "\e[1;36m===== $* =====\e[0m"; }
NB(){ python3 -c "import fcntl,os;f=fcntl.fcntl(0,fcntl.F_GETFL);fcntl.fcntl(0,fcntl.F_SETFL,f&~os.O_NONBLOCK)" 2>/dev/null; }
P(){ echo; NB; read -p "Press Enter to continue..." x; }
R(){ echo -e "\e[1;33m\$ $*\e[0m"; "$@"; }
FF(){ sudo -u $U -H DISPLAY=${DISPLAY:-:0} XAUTHORITY=$HM/.Xauthority firefox "$@" </dev/null >/dev/null 2>&1 & }
DC(){ (cd $PRJ && docker-compose -f $CF "$@"); }
[ "$(id -u)" = 0 ] || { echo "Run with sudo"; exit 1; }
STEP=${1:-1}

if [ $STEP -le 1 ]; then
H "1. Prerequisites: Docker, Docker Compose, OpenSSL, Git"
systemctl stop apt-daily.service apt-daily-upgrade.service 2>/dev/null; killall -q aptd apt-get unattended-upgrade 2>/dev/null
pkill -f "python3 hello.py" 2>/dev/null; docker rm -f docker-nginx c1 c2 c3 >/dev/null 2>&1
echo -e "\e[1;33m\$ sudo apt-get install -y docker-compose openssl git\e[0m"
apt-get install -y docker-compose openssl git 2>&1 | tail -4
echo; R docker --version; R docker-compose --version; R openssl version; R git --version
echo; echo "OS: $(lsb_release -ds), $(dpkg --print-architecture)"
P
fi

if [ $STEP -le 2 ]; then
H "2. Local domain $DOM in /etc/hosts"
grep -q "$DOM" /etc/hosts || echo "127.0.0.1 $DOM www.$DOM" >> /etc/hosts
echo -e "\e[1;33m\$ tail -3 /etc/hosts\e[0m"; tail -3 /etc/hosts
echo; R getent hosts $DOM
echo; R ping -c 2 $DOM
P
fi

if [ $STEP -le 3 ]; then
H "3. Project directory, SSL certificate (OpenSSL) and Nginx configuration"
rm -rf $PRJ; cp -r $SRC/wordpress-ivaniv $PRJ; chmod -R u+w $PRJ
rm -f $PRJ/nginx-conf/certs/*
echo -e "\e[1;33m\$ mkdir wordpress-ivaniv; cd wordpress-ivaniv; mkdir -p nginx-conf/certs; cd nginx-conf/certs\e[0m"
cd $PRJ/nginx-conf/certs
R openssl genrsa -out anhelina-ivaniv.key 2048
R openssl req -new -x509 -key anhelina-ivaniv.key -out anhelina-ivaniv.crt -days 365 -subj "/C=UA/ST=Lviv/L=Lviv/O=Lviv Polytechnic/OU=PP-25/CN=$DOM"
echo; echo -e "\e[1;33m\$ openssl x509 -in anhelina-ivaniv.crt -noout -subject -issuer -dates\e[0m"
openssl x509 -in anhelina-ivaniv.crt -noout -subject -issuer -dates
echo; R ls -l
chown -R $U:$U $PRJ
P
H "3b. nginx-conf/nginx.conf"
cat -n $PRJ/nginx-conf/nginx.conf
P
fi

if [ $STEP -le 4 ]; then
H "4. Environment variables (.env), git init, .gitignore, .dockerignore"
cd $PRJ
echo -e "\e[1;33m\$ cat .env\e[0m   (passwords hidden)"; sed 's/\(PASSWORD=\).*/\1********/' .env
sudo -u $U git init -q . 2>/dev/null || git init -q .
echo; R git init
echo; echo -e "\e[1;33m\$ cat .gitignore\e[0m"; cat .gitignore
echo; echo -e "\e[1;33m\$ cat .dockerignore\e[0m"; cat .dockerignore
echo; echo -e "\e[1;33m\$ ls -la\e[0m"; ls -la
chown -R $U:$U $PRJ
P
fi

if [ $STEP -le 5 ]; then
H "5. docker-compose: services db, wordpress, webserver"
cd $PRJ; echo -e "\e[1;33m\$ cat $CF\e[0m"; cat $CF
P
H "5b. Differences from docker-compose.yml (methodology) for 32-bit Ubuntu"
diff docker-compose.yml $CF
echo; echo -e "\e[1;33m\$ cat db-i386/Dockerfile\e[0m"; cat db-i386/Dockerfile
P
fi

if [ $STEP -le 6 ]; then
H "6. Start containers: docker-compose up -d"
cd $PRJ
echo -e "\e[1;33m\$ sudo docker-compose -f $CF up -d --build\e[0m"
docker-compose -f $CF up -d --build 2>&1 | grep -v -E "^ ---> |Removing intermediate|^\s*$" | tail -30
echo "Waiting 25 s for the database..."; sleep 25
if ! docker ps --format '{{.Names}}' | grep -q webserver-ivaniv; then
  if docker logs webserver-ivaniv 2>&1 | grep -q -i "address family\|\[::\]"; then
    echo "-> no IPv6 inside containers: removing 'listen [::]' lines and restarting webserver"
    sed -i '/listen \[::\]/d' nginx-conf/nginx.conf; docker-compose -f $CF up -d; sleep 5
  fi
fi
P
H "6b. docker-compose ps, logs, networks, volumes"
echo -e "\e[1;33m\$ sudo docker-compose ps\e[0m"; DC ps
echo; echo -e "\e[1;33m\$ sudo docker-compose logs db-ivaniv | tail\e[0m"; DC logs db-ivaniv 2>&1 | tail -6
echo; R docker network ls
echo; R docker volume ls
P
H "6c. Check HTTP -> HTTPS redirect and WordPress"
echo -e "\e[1;33m\$ curl -I http://$DOM\e[0m"; curl -sI http://$DOM | head -4
echo -e "\e[1;33m\$ curl -kI https://$DOM\e[0m"; curl -skI https://$DOM | head -6
echo; echo -e "\e[1;33m\$ sudo docker-compose logs webserver-ivaniv | tail -4\e[0m"; DC logs webserver-ivaniv 2>&1 | tail -4
FF https://$DOM
echo; echo "Firefox opened https://$DOM - finish WordPress installation, then press Enter"
P
fi

if [ $STEP -le 7 ]; then
H "7. Own WordPress page (WP-CLI)"
docker cp $SRC/wp-cli.phar wordpress-ivaniv:/tmp/wp >/dev/null; docker cp $SRC/page.html wordpress-ivaniv:/tmp/page.html
W(){ docker exec -u www-data -e HOME=/tmp wordpress-ivaniv php /tmp/wp --path=/var/www/html "$@" 2>&1 | grep -v -i "deprecated\|notice"; }
W option update blogname "WordPress Іванів Ангеліни"
W option update blogdescription "РГР з дисципліни «Операційні системи», ПП-25"
ID=$(docker exec -u www-data -e HOME=/tmp wordpress-ivaniv sh -c 'php /tmp/wp --path=/var/www/html post create --post_type=page --post_status=publish --post_title="РГР: WordPress у Docker Compose" --post_content="$(cat /tmp/page.html)" --porcelain' 2>/dev/null | tail -1)
echo "Created page ID: $ID"
W option update show_on_front page; W option update page_on_front $ID
echo; echo -e "\e[1;33m\$ wp post list --post_type=page\e[0m"; W post list --post_type=page --fields=ID,post_title,post_status
echo; echo -e "\e[1;33m\$ wp option get siteurl / blogname\e[0m"; W option get siteurl; W option get blogname
echo; echo -e "\e[1;33m\$ wp user list\e[0m"; W user list --fields=ID,user_login,roles
FF https://$DOM
P
fi

if [ $STEP -le 8 ]; then
H "8. Git commit and project files"
cd $PRJ; chown -R $U:$U $PRJ
G(){ sudo -u $U git "$@"; }
G config user.name "Anhelina Ivaniv"; G config user.email "ivaniv.pp25@student.local"
G add -A; G commit -q -m "RGR: WordPress + Nginx + MySQL in Docker Compose" 2>&1 | tail -2
echo -e "\e[1;33m\$ git status\e[0m"; G status
echo; echo -e "\e[1;33m\$ git log --stat\e[0m"; G log --stat | head -24
echo; echo -e "\e[1;33m\$ sudo docker-compose ps\e[0m"; DC ps
P
fi
echo "Done."
