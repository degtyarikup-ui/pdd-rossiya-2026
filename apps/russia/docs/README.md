# Документация

Начинать с `CLAUDE.md` (правила работы) и `docs/architecture.md` (карта кода).

| Тема | Где |
| --- | --- |
| Приложение Flutter | [application/README.md](application/README.md) |
| Сервер и API | [server/README.md](server/README.md) |
| Серверная и локальная админки | [admin/README.md](admin/README.md) |
| Контент, генераторы и сайт | [content/README.md](content/README.md) |
| Видеоразборы АВ | [План 800 и производство](video/question-lessons/README.md) · [В приложении](application/question-video.md) |
| Рабочая папка и очистка | [ops/workspace-cleanup.md](ops/workspace-cleanup.md) |
| Переход к приложениям RU/BY | [Пошаговый план](architecture/multi-app-migration.md) |
| Карта кода | [architecture.md](architecture.md) |
| Проверки перед коммитом | [testing.md](testing.md) |
| **Сборка Android на другом компьютере, загрузка зависимостей, Wi-Fi** | [build/android.md](build/android.md) |
| **Вход, оплата, Премиум** | [premium/README.md](premium/README.md), [web-payments-launch](premium/web-payments-launch.md), [web-auth](premium/web-auth.md), [subscription-fix](premium/subscription-fix-2026-10-02.md) |
| 3D-игра и мини-игры | [game/README.md](game/README.md) |
| **Значки достижений (3D-формат, карточка, уровни)** | [application/achievements-3d.md](application/achievements-3d.md) |
| Релизы и сторы | [release/](release/) — выпуск через API ([store-api.md](release/store-api.md)), аудиты, листинг Play, политика конфиденциальности, промпты обновления |
| Надёжность приложения | [Общая задача и критерии выпуска](ops/reliability-2026-12-25.md) |
| Эксплуатация | [ops/](ops/) — логирование ошибок, уведомления, аналитика, разбор сбоев |
| Источники пользователей и покупки Premium | [ops/user-acquisition.md](ops/user-acquisition.md) — поля, переходы сайт → магазин → аккаунт, ограничения поиска в сторах |
| Рилсы на перекрёстках | [Утверждённый формат](video/reels_3d.md), [10 сценариев](video/intersection_reels_scenarios.md) |
| Рилсы с выбором знака | [Утверждённый формат «Выбери знак»](video/sign_choice_reels.md), [потенциал по знакам и разметке](video/sign_choice_capacity_2026-10-25.md) |
| Рилсы «Билет на столе» | [Формат, эталон и сборка нового выпуска](../tools/desk_ticket_reel/README.md) |
| SEO и маркетинг | [seo/](seo/) — план, автоматизация, реестр фактов |
| Продукт и UX | [product/ux-ui-roadmap.md](product/ux-ui-roadmap.md), [product/rating-system.md](product/rating-system.md) |

Также: `server/install-notifier/README.md` (воркер), `tools/*/README.md`
(инструменты), `web_landing/` (сайт; блог — генератор, см. `CLAUDE.md`).

Новый документ кладите в папку темы; датированные отчёты называйте
`<тема>-ГГГГ-ММ-ДД.md`.
