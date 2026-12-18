# Офлайн-база Израиля

Из корня global/ перед первой сборкой выполните

```sh
python3 content_pipeline/israel/import_datagov.py --download
python3 content_pipeline/israel/verify_bank.py
```

Повторный запуск без --download использует локальный кеш raw/. Python 3.9+, curl.
Дампы, архив и изображения не входят в Git. Скрипт сверяет SHA-256 трёх XML и
совокупный SHA-256 имён и содержимого JPEG. При изменении источника сначала
проверьте обновление и условия публикации, затем обновите хеши и версию.

## Источники и ограничения

Ministry of Transport and Road Safety, Israel. В метаданных каталога указана
Creative Commons Attribution (cc-by, без номера версии).
[RU](https://data.gov.il/api/3/action/package_show?id=tqru) и
[EN](https://data.gov.il/api/3/action/package_show?id=tqen) — XML от 15.07.2019,
[HE](https://data.gov.il/api/3/action/package_show?id=tqhe) — XML от 05.12.2021.
Это даты файлов. Совпадение с текущим живым экзаменом не установлено.

Приведены к JSON, убрана HTML-разметка, нормализованы пробелы, порядок
ответов и обозначение B. Ключ проверяется по тексту правильного варианта
для каждого языка. Из 1803 номеров 0713 есть только в EN. Группы прав
берутся из выбранного языка, поскольку разметка иногда отличается.
В RU 1169 исходник повторяет один неверный вариант. Правильный однозначен.
Объяснения в XML отсутствуют.

Старый tqpic.mot.gov.il недоступен. Офлайн JPEG по именам из XML взяты из
[архивной копии файлов министерства](https://github.com/Sergey-Bar/lamed-plus/tree/729fb2a4d70d551ff6028ed902441d8048e8eef1/public/assets/official).
Код и учебные материалы этого проекта в сборку не входят. Перед выпуском
проверьте актуальность по [банку Минтранса](https://www.gov.il/he/Departments/DynamicCollectors/theoryexamhe_data),
условия распространения изображений и атрибуцию.
