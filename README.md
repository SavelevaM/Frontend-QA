# Портфолио Frontend / QA

Это отдельный проект для Linux VPS с Docker Compose v2. Для обычного статического хостинга достаточно загрузить содержимое app в отдельный корень сайта.

## Первая установка на VPS

1. Создайте отдельный репозиторий GitHub с веткой main. Корень репозитория — папка Port_frontend_qa, включая .github. Не используйте репозиторий и ключ от UX/UI.
2. Создайте на своём компьютере отдельную пару ключей для Actions командой `ssh-keygen -t ed25519 -f ~/.ssh/portfolio_frontend_qa -N ''`. Не добавляйте ключи в репозиторий.
3. На сервере нужны Docker Compose v2, OpenSSH, rsync и [rrsync](https://download.samba.org/pub/rsync/rrsync.1) с поддержкой -wo и -munge. Скопируйте проект во временную папку на сервере. Из неё один раз выполните команду ниже, подставив содержимое файла portfolio_frontend_qa.pub.

```bash
sudo env DEPLOY_PUBLIC_KEY='ssh-ed25519 ...' bash deploy-user-setup.sh
```

Скрипт создаёт пользователя deploy-frontend-qa без группы docker, каталог /opt/projects-prod/portfolio-frontend-qa и контейнер portfolio-frontend-qa. Ключ принимает только загрузку через rrsync в app, включая удаление устаревших файлов. Конфигурация остаётся у root. Если установка прервалась после создания пользователя, проверьте выполненные шаги перед продолжением вручную.

4. Направьте DNS нового поддомена на VPS. В обратном прокси, подключённом к сети inside-net, создайте отдельное правило для этого имени с адресом `http://portfolio-frontend-qa:80`. Включите HTTPS. Не заменяйте правило первого сайта. Если прокси работает на хосте вне Docker, потребуется отдельно настроить свободный локальный порт. После пересоздания контейнера проверьте, что прокси обновил его IP.
5. В Settings → Secrets and variables → Actions нового репозитория добавьте секреты.

| Имя | Значение |
|---|---|
| QA_HOST | DNS-имя или IPv4 сервера SSH |
| QA_PORT | Порт SSH |
| QA_SSH_KEY | Полный приватный ключ portfolio_frontend_qa |
| QA_KNOWN_HOSTS | Проверенная строка known_hosts для QA_HOST, при нестандартном порте в формате [хост]:порт тип ключ |

Сверьте отпечаток ключа хоста с данными консоли провайдера. Запустите Actions → Deploy Frontend QA → Run workflow и проверьте оба адреса. Перед публикацией при необходимости добавьте отдельный счётчик Яндекс Метрики в app/index.html.

## Обновления

Изменения app в main публикуются автоматически. Содержимое app на сервере синхронизируется с репозиторием, поэтому храните там только файлы сайта. Для отката верните нужную версию app в main.

При изменении nginx.conf или docker-compose.yaml администратор отдельно копирует их в /opt/projects-prod/portfolio-frontend-qa и выполняет из этого каталога следующие команды.

```bash
docker compose -p portfolio-frontend-qa config --quiet
docker compose -p portfolio-frontend-qa run --rm --no-deps frontend-qa nginx -t
docker compose -p portfolio-frontend-qa up -d --force-recreate frontend-qa
```
