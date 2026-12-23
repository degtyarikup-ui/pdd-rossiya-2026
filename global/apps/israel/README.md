# ПДД Израиль

Версия 1.0.2 использует клиент основного приложения в автономной израильской сборке. Доработки общего приложения не попадают в эту копию автоматически. Начальная версия интерфейса перенесена из дерева репозитория на d6c2985c.

## Обновление 1.0.2

- Из изменений основного клиента по 95df9ee4 включены обновления навигации, учебного плана, тренировки, экзамена, профиля, статистики, голосового сопровождения, поддержки, входа и восстановления покупок. В ленте только вопросы. Игр, игровых наград, Godot и российских платёжных сценариев в сборке нет.
- Дневная статистика за последние 30 дней накапливается с момента обновления. При входе гостевой прогресс переносится однократно. При смене аккаунта сохраняются раздельные данные. Для коротких наборов применяется та же доля допустимых ошибок, что и на экзамене.
- Перед запуском обновлённого клиента применить миграцию 0008 и выпустить израильский Worker. Проверку каталога подписок и снимки на трёх языках можно повторить через `flutter test --no-pub --dart-define=SCHOOL_PILOT=false --dart-define=IL_QA_OUTPUT=/путь/к/снимкам test/market_flows.dart test/store_screens.dart`. В этих тестах ответы магазинов имитируются.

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

Для пересборки иконок из макета `tool/brand/icon.svg` и исходного маскота `tool/brand/cone.png` используется `python3 tool/build_icons.py` с rsvg-convert.

## Отличия и данные

- У билетов по 30 вопросов. Последний набор может быть короче. Пробный экзамен всегда выбирает 30 разных вопросов. Интерфейс следует системному языку, прочие языки открывают иврит. Все сообщения интерфейса переведены на русский, английский и иврит. Для иврита включено направление справа налево и встроен Noto Sans Hebrew. Исходный шрифт и лицензия доступны в [Google Fonts](https://github.com/google/fonts/tree/main/ofl/notosanshebrew).
- Три устаревших вопроса исключены из занятий. Справочник составлен из вопросов и верных ответов, это учебный материал. Знаки и разметка относятся к одной теме. Состояние базы и ограничения на использование иллюстраций описаны в [памятке по импорту](../../content_pipeline/israel/README.md).
- При изменении базы проверьте количество вопросов в TicketCategory и тест на совпадение с данными по всем языкам. Для каждого языка используйте свой набор разрешённых категорий.
- Вход для гостя в ленту открыт. Озвучка использует установленные системные голоса. Напоминания и история занятий работают локально. Чат поддержки работает через израильский API. Почта и Telegram доступны в шапке чата.

## Подключённые службы и подготовка к выпуску

- Приложение использует [израильский Worker и D1](server/README.md). Адрес API задан в BackendConfig. IL_APP_HOST относится к сайту и указывается без схемы. [Поддержка Израиля](https://pdd-install-notifier.sergei-pdd.workers.dev/admin?country=il#support) работает в общей панели с израильской базой. Порядок передачи отдельных сообщений и фото описан в [разделе Telegram](server/README.md#telegram-для-израиля).
- Локальный secrets/production.json содержит IL_GOOGLE_IOS_CLIENT_ID, IL_GOOGLE_WEB_CLIENT_ID, ENABLE_REMOTE_PUSH и параметры Firebase проекта pdd-israel-theory. Для iOS в secrets/Israel.xcconfig задаётся IL_GOOGLE_REVERSED_CLIENT_ID. Файлы исключены из Git. Для тестов без интеграций можно опустить флаг --dart-define-from-file.
- Параметры Firebase включают IL_FIREBASE_PROJECT_ID, IL_FIREBASE_SENDER_ID, IL_FIREBASE_API_KEY, IL_FIREBASE_ANDROID_APP_ID, IL_FIREBASE_IOS_API_KEY, IL_FIREBASE_IOS_APP_ID и IL_FIREBASE_IOS_BUNDLE_ID. Отправка и подписки используют только израильский проект. В Firebase зарегистрированы отладочный сертификат и локальный сертификат загрузки Android. После подключения Play App Signing добавьте также отпечатки сертификата подписи приложения из Play Console.
- Зарегистрированы online.pdddrive.israel и расширения StreakWidget и NotificationService. Проверить привязку group.online.pdddrive.israel.streak к приложению и виджету, профили подписи, APNs в Firebase и входы на физических устройствах. Нативный вход Apple рассчитан на iOS. Веб-входу Apple нужен отдельный Services ID и callback. Клиент Telegram сохранён. Его кнопка скрыта до подключения отдельного бота и проверки входа на сервере.
- До запуска продаж нужны карточки приложения и подписки в обоих магазинах, проверка продлений и возвратов, тесты покупок, ссылки на магазины, документы и подтверждение прав на материалы. Перед отправкой задайте IL_PRIVACY_URL, IL_TERMS_URL и IL_APP_STORE_ID в файле параметров сборки. Проверьте ссылки в настройках и на экране подписки.

## Подпись Android

Для локальной сборки AAB используйте из каталога приложения следующую команду.

```sh
flutter build appbundle --release --dart-define-from-file=secrets/production.json
```

Gradle подписывает release только ключом secrets/israel-upload.jks с псевдонимом israel-upload. В secrets/signing.properties находятся storePassword и keyPassword. Эти файлы не входят в репозиторий. Сохраняйте резервную копию ключа и паролей в защищённом хранилище. Отладочная подпись для release отключена. Перед загрузкой сравните сертификат пакета с сертификатом загрузки для online.pdddrive.israel в Play Console.

## Первая публикация 1.0.0

Основной язык карточек и резервный язык приложения — иврит. Для русской и английской локалей системы остаётся соответствующий язык. Материалы для магазинов создаются из рабочих экранов через `flutter test --no-pub --dart-define=SCHOOL_PILOT=false -r expanded test/store_screens.dart`. Перед загрузкой проверяйте скриншоты и экспортируйте без альфа-канала. Изображения остаются за пределами репозитория.

С версии 1.0.1 Premium подключён через Google Play Billing и StoreKit. Цены и сроки загружаются из соответствующего магазина, доступ подтверждает сервер. Для бесплатной сборки Android используйте `--dart-define=IL_STORE_SALES=false`, для iOS используйте `--dart-define=IL_APPSTORE_SALES=false`. Перед публичным выпуском проверьте покупку, восстановление, продление и отзыв доступа с лицензионным тестировщиком Google Play и в Sandbox Apple.

Израильский Worker отдаёт публичные страницы /privacy, /delete-account, /support, /terms и /sources с параметром lang=he, ru или en. Первичный источник — [банк вопросов Минтранса Израиля](https://www.gov.il/he/Departments/DynamicCollectors/theoryexamhe_data). Приложение независимо от государственных органов.
