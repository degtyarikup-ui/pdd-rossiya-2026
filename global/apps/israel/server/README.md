# Сервер приложения «ПДД Израиль»

Рабочий адрес [проверки API и базы](https://pdd-israel-api.sergei-pdd.workers.dev/health).
Клиент использует один адрес для всех запросов. У Worker собственная D1
`pdd-israel-db`, два ограничителя частоты и ежедневная очистка просроченных
сессий и событий старше 90 дней. Общими остаются аккаунт и квоты Cloudflare.
Нет привязок к чужим Worker, доменам, ботам, очередям или хранилищам.

## Проверка и выпуск

Команды выполнять из global/apps/israel/server с Node 24+ и Wrangler 4.
Перед публикацией проверить аккаунт и единственную базу в выводе dry-run.
Идентификатор D1 в конфигурации не даёт доступа к данным.

```sh
npm ci --ignore-scripts
npm test
wrangler whoami
wrangler deploy --dry-run --config wrangler.toml --name pdd-israel-api
wrangler d1 migrations apply pdd-israel-db --remote --config wrangler.toml
wrangler deploy --config wrangler.toml --name pdd-israel-api
curl -fsS https://pdd-israel-api.sergei-pdd.workers.dev/health
```

## Возможности

- Установка, события обучения и диагностика записываются в il_installs и il_events. Идентификатор установки хешируется. Для сообщений об ошибках сохраняются только технические поля. Заголовок x-pdd-app — публичная метка приложения. Он не подтверждает личность.
- Токен Apple проверяется для online.pdddrive.israel. Google требует отдельный израильский OAuth Web Client ID через `wrangler secret put IL_GOOGLE_AUDIENCE --name pdd-israel-api` и такой же IL_GOOGLE_WEB_CLIENT_ID в сборке. Используются подписанные ID-токены. Сервер хранит только хеши сессий. Нужна проверка входа на подписанной сборке.
- Синхронизация после входа поддерживает B, A, C1, C, D, 1. Обновление сверяет ревизию перед записью. Снимок и учёт начисленных баллов сжимаются вместе. Недельный и месячный рейтинги используют часовой пояс Asia/Jerusalem. Реферальный код доступен через профиль. В первую неделю друг может один раз активировать код старшего аккаунта. Оба получают по два дня по правилам исходного приложения.
- Уведомления внутри приложения выбираются из il_broadcasts по language (he, ru, en или *), start_ms и end_ms в миллисекундах Unix. У записи должен быть UUID, payload содержит JSON с title, body и kind. В il_releases задаются метаданные доступных обновлений для платформы. Пустые таблицы не вызывают показ объявлений.
- До отдельной настройки недоступны платёжные интеграции и проверка чеков, коммерческие промокоды, внешние push, ИИ, школы, вход Telegram и Яндекс, веб-авторизация и российская админка. Статус Premium берётся из D1. Клиент не выдаёт себе доступ.

## Поддержка

Открыть консоль именно pdd-israel-db в Cloudflare D1. В очереди жалоб il_reports хранятся номер вопроса, категория, язык и сообщение. Чат и фотографии доступны клиенту по сессии или секрету гостя. Операторы используют доступ к израильской D1. Ответы появляются в приложении при обновлении чата. Telegram-пересылки нет.

```sql
SELECT id, client, language, text, sender, ts FROM il_messages ORDER BY ts DESC LIMIT 30;
SELECT id, question, category, language, message FROM il_reports ORDER BY created DESC LIMIT 30;
```

Для ответа заменить два строковых значения в примере. Выбрать ID сообщения пользователя из нужной переписки и экранировать одинарные кавычки в тексте удвоением. Не копировать текст из входящих сообщений в SQL.

```sql
INSERT INTO il_messages(id,client,sender,text,ts)
SELECT lower(hex(randomblob(16))),client,'support','Текст ответа',unixepoch()*1000
FROM il_messages WHERE id='ID сообщения' AND sender='user';
```
