# packages/pdd_core

Общий движок экзамена и модели данных для всех стран:
- `CountryConfig` + `ExamRules` + `PddUiStrings` (конфигурация страны, лимиты, языки, обязательный дисклеймер).
- `Question` / `QuestionBank` (загрузка единого JSON-формата вопросов с поддержкой мультиязычности).
- `ExamSession` (таймер, режимы `singleChoice`, `trueFalse`, `multiChoice`, учёт ошибок и исхода).

Любой фикс в `ExamSession` или парсере сразу работает во всех странах `apps/*`.
После правок: `cd packages/pdd_core && flutter test`.
