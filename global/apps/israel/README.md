# ПДД Израиль

Версия 0.6 использует клиент основного приложения в автономной израильской сборке. Доработки общего приложения не попадают в эту копию автоматически. Начальная версия интерфейса перенесена из дерева репозитория на d6c2985c.

## Локальная проверка

Выполните из каталога global после установки Flutter и платформенных SDK.

```sh
flutter pub get
python3 content_pipeline/israel/import_datagov.py --download
python3 content_pipeline/israel/verify_bank.py
cd apps/israel
flutter gen-l10n
flutter test --no-pub
flutter build apk --debug --target-platform android-arm64 --dart-define-from-file=secrets/production.json
flutter build ios --simulator --debug --no-codesign --dart-define-from-file=secrets/production.json
```

Для пересборки иконок из фирменного векторного маскота используется `python3 tool/build_icons.py` с rsvg-convert.

## Отличия и данные

- У билетов по 30 вопросов. Последний набор может быть короче. Пробный экзамен всегда выбирает 30 разных вопросов. Интерфейс следует системному языку, прочие языки открывают русский. Все сообщения интерфейса переведены на русский, английский и иврит. Для иврита включено направление справа налево и встроен Noto Sans Hebrew. Исходный шрифт и лицензия доступны в [Google Fonts](https://github.com/google/fonts/tree/main/ofl/notosanshebrew).
- Три устаревших вопроса исключены из занятий. Справочник составлен из вопросов и верных ответов, это учебный материал. Знаки и разметка относятся к одной теме. Состояние базы и ограничения на использование иллюстраций описаны в [памятке по импорту](../../content_pipeline/israel/README.md).
- При изменении базы проверьте количество вопросов в TicketCategory и тест на совпадение с данными по всем языкам. Для каждого языка используйте свой набор разрешённых категорий.
- Вход для гостя в ленту открыт. Озвучка использует установленные системные голоса. Напоминания и история занятий работают локально. Чат поддержки работает через израильский API. Почта и Telegram доступны в шапке чата.

## Подключённые службы и подготовка к выпуску

- Приложение использует [израильский Worker и D1](server/README.md). Адрес API задан в BackendConfig. IL_APP_HOST относится к сайту и указывается без схемы. В [панели Израиля](https://pdd-israel-api.sergei-pdd.workers.dev/admin) нужен отдельный вход.
- Локальный secrets/production.json содержит IL_GOOGLE_IOS_CLIENT_ID, IL_GOOGLE_WEB_CLIENT_ID, ENABLE_REMOTE_PUSH и параметры Firebase проекта pdd-israel-theory. Для iOS в secrets/Israel.xcconfig задаётся IL_GOOGLE_REVERSED_CLIENT_ID. Файлы исключены из Git. Для тестов без интеграций можно опустить флаг --dart-define-from-file.
- Параметры Firebase включают IL_FIREBASE_PROJECT_ID, IL_FIREBASE_SENDER_ID, IL_FIREBASE_API_KEY, IL_FIREBASE_ANDROID_APP_ID, IL_FIREBASE_IOS_API_KEY, IL_FIREBASE_IOS_APP_ID и IL_FIREBASE_IOS_BUNDLE_ID. Отправка и подписки используют только израильский проект. Для Android зарегистрированы отпечатки отладочного сертификата. Для релиза нужны ключ загрузки, настройка подписи вместо debug и отпечатки Play App Signing.
- Зарегистрированы online.pdddrive.israel и расширения StreakWidget и NotificationService. Проверить привязку group.online.pdddrive.israel.streak к приложению и виджету, профили подписи, APNs в Firebase и входы на физических устройствах. Нативный вход Apple рассчитан на iOS. Веб-входу Apple нужен отдельный Services ID и callback. Яндекс и Telegram требуют отдельных провайдеров и серверной проверки.
- До запуска продаж нужны карточки приложения и подписки в обоих магазинах, проверка продлений и возвратов, тесты покупок, ссылки на магазины, документы и подтверждение прав на материалы. Сборки 0.6.0 для отладки и симулятора в магазины не отправляются.
