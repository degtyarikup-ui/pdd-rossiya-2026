# apps/israel — ПДД Израиль (Теория)

Тонкая страновая оболочка: весь UI и движок экзамена живут в `../../packages/`.

- Bundle ID / Application ID: `online.pdddrive.israel`
- Правила экзамена: 30 вопросов (MC), 40 минут, макс. 4 ошибки.
- Языки: `ru` (по умолчанию), `en`, `he` (RTL).
- Источник базы: Минтранс Израиля (`https://data.gov.il/dataset/tqru`, `tqhe`), открытая гослицензия с коммерческим использованием.
- Импорт полной базы: `python3 ../../content_pipeline/israel/import_datagov.py --help`.
- Не импортировать другие папки из `apps/*`; общие баги править в `../../packages/`.
