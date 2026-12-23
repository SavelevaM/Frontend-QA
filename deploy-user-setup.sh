#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
site=/opt/projects-prod/portfolio-frontend-qa
user=deploy-frontend-qa
[[ $EUID == 0 ]] || { echo "Запустите от root"; exit 1; }
key=${DEPLOY_PUBLIC_KEY:?Укажите отдельный открытый SSH-ключ}
[[ $key =~ ^ssh-ed25519[[:blank:]][A-Za-z0-9+/=]+([[:blank:]][^[:cntrl:]]*)?$ ]]
ssh-keygen -lf - <<< "$key" >/dev/null
command -v rsync >/dev/null
receiver=$(command -v rrsync) || { echo "Установите rrsync"; exit 1; }
docker compose version
docker compose -f docker-compose.yaml config --quiet
[[ -s app/index.html && -f nginx.conf ]]
[[ ! -L "$site" && ! -L "$site/app" && ! -L /opt/projects-prod ]]
if id "$user" >/dev/null 2>&1; then
  echo "Пользователь уже существует. Скрипт предназначен для первой установки."
  exit 1
fi
if [[ -e "$site" ]]; then
  echo "Каталог уже занят. Проверьте путь установки."
  exit 1
fi
docker network inspect inside-net >/dev/null 2>&1 || docker network create inside-net
useradd -m -U -s /bin/bash "$user"
home=$(getent passwd "$user" | cut -d: -f6)
install -d -m 755 "$site"
install -m 644 docker-compose.yaml nginx.conf "$site/"
install -d -m 755 -o "$user" -g "$user" "$site/app"
rsync -rt --exclude='.DS_Store' --chown="$user:$user" --chmod=D755,F644 -og app/ "$site/app/"
install -d -m 700 -o "$user" -g "$user" "$home/.ssh"
printf 'restrict,command="%s -wo -munge %s/app" %s\n' "$receiver" "$site" "$key" > "$home/.ssh/authorized_keys"
chmod 600 "$home/.ssh/authorized_keys"
chown "$user:$user" "$home/.ssh/authorized_keys"
if command -v restorecon >/dev/null; then restorecon -RF "$home/.ssh"; fi
cd "$site"
docker compose -p portfolio-frontend-qa up -d frontend-qa
docker compose -p portfolio-frontend-qa exec -T frontend-qa nginx -t
