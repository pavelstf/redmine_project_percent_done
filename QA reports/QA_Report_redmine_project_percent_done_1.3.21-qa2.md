# QA доклад — redmine_project_percent_done 1.3.21 (QA build qa2)

Дата: 2026-11-27 · Пакет: `redmine_project_percent_done-1.3.21-qa-bundle-20261126-qa2.zip`

## Заключение

**Препоръка: READY WITH CONDITIONS — приема се за staging. За production — след gate-овете по-долу.**

- **Находките от qa1:** и шестте (PPD-21-01…06) са **затворени** и проверени независимо върху реален Redmine 6.1.2 / MariaDB 10.11.
- **Тестовете на автора на MariaDB:** **177 runs, 0 failures, 0 errors, 3 очаквани skips**, при това на чиста база, без никакви заобикаляния. При qa1 бяха 1 failure и 12 errors.
- **Миграциите:** fresh, частична 001 и 6 upgrade варианта с реални исторически редове. Данните са непроменени по checksum, FK са възстановени, а консистентните 32-bit схеми не се разширяват.
- **„Няма изчислим прогрес“:** UI, sidebar, REST JSON/XML и PB вече не показват фалшив 0%, а истинският 0% остава число. Браузър: **46/46** за този сценарий и **46/46** за пълния тест от qa1 (при qa1: 41/46).
- **Staging скриптове:** точният README блок, повторно пускане на идентичен build, засичане на ръчно променен файл, rollback по маркер и по изричен път, rollback при записана миграция 3 и повторен upgrade — всички PASS.
- **Нови находки:** само ниски (P3 и наблюдения).

**Gate-ове преди production (непроменени от ръководството на автора):**

1. Пускане на реалния GCR staging с **PPH 0.7.2**. Тук PPH адаптерът е BLOCKED, защото plugin-ът липсва.
2. **Commit и tag** на кода. Сега е некомитнато работно дърво.
3. Уведомяване на REST клиентите, че `percent_done`/`raw_percent_done` вече могат да са `null` (виж наблюденията).

---

## Идентичност на пакета

| Проверка | Резултат |
| --- | --- |
| `sha256sum -c SHA256SUMS-1.3.21-qa2` | ✅ 9/9 OK. Хешът на SHA256SUMS (`07A36303…`) съвпада с `QA_MANIFEST.json` |
| Staging ZIP `154C106D…`, 180 547 B (= проверката в скрипта) | ✅ 103 файла, 103/103 SHA съвпадат с вътрешния manifest. SHA на manifest-а = `4949ACB1…`, както е зашит в скрипта |
| Source ZIP | ✅ 217 файла, 217/217 SHA съвпадат |
| `source_snapshot_sha256` | ✅ независимо преизчислен: `0C048535…B97FA1` |
| Код в staging ZIP = код в source ZIP | ✅ |
| Текстови файлове с CR | ✅ 0 |
| Произход | ⚠️ `afea85a3` + некомитнато работно дърво (`workspace-1.3.21-qa2`), без tag |

**Runtime промени спрямо qa1:**

| Област | Промяна |
| --- | --- |
| Миграции | `001` е идемпотентна (`table_exists?`/`index_exists?`/`foreign_key_exists?`, `bigint` референции, възстановяване на частично състояние); нова `003_align_history_reference_types.rb` |
| Контролер, `show.api.rsb`, helper, `_overview`, `_sidebar`, `show.html.erb` | null/„недостъпен“ прогрес; броячите са преместени при другите изключвания |
| `calculation_result.rb` | `progress_available?` и `unavailable_reason` |
| `snapshot_collector.rb` | `duration_ms` е по monotonic clock |
| Локали | 50 файла |
| CI | `.github/workflows/redmine-databases.yml` (MariaDB 10.11, MySQL 8.0) |

Калкулаторът и Public API са **байт по байт** същите като в qa1.

## Среда

Същата като за qa1, за да са сравними резултатите:

- **Платформа:** Redmine 6.1.2, Rails 7.2.3, Ruby 3.2.3, MariaDB 10.11.14, Chrome headless.
- **Имитация на staging хоста:** потребител `deployment-account`, път `<deployment path>`, venv обвивка. Изходна версия PPD 1.3.20-r2 (без r3-text overlay), Project Budget 0.1.8 с прогрес и бюджетно поле.
- **Данни:** синтетични проекти от qa1. Добавени са ppd-empty, ppd-nonprog (само Rejected), ppd-ignored (само без оценка) и ppd-zero (истински 0% при положително тегло).
- **Отделна среда за миграциите:** `/tmp/ppdmig` с база за всеки сценарий, ядро на Redmine + 1 проект + исторически редове (2 runs, 2 snapshots, 3 issue snapshots).

---

## Повторна проверка на находките от qa1

| ID | Статус | Доказателство в qa2 |
| --- | --- | --- |
| PPD-21-01 (P2) миграцията пада на MariaDB | ✅ **Затворена** | Fresh 001–003 → rc 0, всички референции `bigint`, 4 FK (`CASCADE` / `SET NULL` / `SET NULL` / `CASCADE`). Повторно пускане → no-op. Тестовата база се мигрира без заобикаляне. Upgrade вариантите са в таблицата по-долу |
| PPD-21-02 (P2) фалшив 0% при недостъпен прогрес | ✅ **Затворена** | 5 проекта × 3 места × EN/BG: празен, само невалидни, само non-progress → `no_eligible_issues`; само игнорирани без оценка → `no_usable_weight`. Overview и sidebar: „Unavailable“ / „Недостъпен“, предупреждение с причината, **без лента и без 0%**. Детайлите — също. Истинският 0% (ppd-zero) → „0%“ с лента. REST JSON: `null` + `progress_available:false` + причина; XML: `nil="true"`; истинският 0% → числото `0` и `true`. PB при бюджет и недостъпен прогрес: provider връща `nil`, панелът не показва ред за прогрес |
| PPD-21-03 (P3) смесени часовници | ✅ **Затворена** | `duration_ms` е по `CLOCK_MONOTONIC` (`snapshot_collector.rb:37`, `:338`). 11-те теста на колектора минават на MariaDB без `travel_to` |
| PPD-21-04 (P3) PPH тестове без skip | ✅ **Затворена** | Без PPH: точно 3 skips — двата PPH теста и SQLite DDL тестът, пропуснат на MySQL по дизайн. Основният тест за невалиден родител остава активен и минава |
| PPD-21-05 (P3) маркерът се презаписва | ✅ **Затворена** | Повторно пускане на идентичен build → `IDENTICAL_BUILD_VERIFIED`, `SUCCESS: … rollback marker and history unchanged`; 0 нови backup-а, маркерът не се променя. Rollback приема изричен път (backup на 1.3.20 → `ROLLBACK_VERSION_OK=1.3.20`); път извън `plugins/` → `Unsafe backup path` |
| PPD-21-06 (P3) козметика | ✅ **Затворена** | Временната директория е `ppd-staging-1.3.21-qa2.*`; няма коментар за r2 overlay; двата брояча са след „Unestimated issue count“, при останалите изключвания |

## Миграции — MariaDB 10.11 (реални DDL)

| # | Изходно състояние | Резултат | Типове след | FK след | Редове |
| --- | --- | --- | --- | --- | --- |
| S1 | Празна база | ✅ 1, 2, 3; повторно пускане — no-op | всички `bigint` | 4/4 | — |
| S2 | **Частична 001 от стария код** (2 таблици, `int` референции, без запис в `schema_migrations`; старият код блокира и при повторно пускане) | ✅ qa2 довършва 1, 2, 3 | `bigint` | 4/4, всички индекси | — |
| S3 | 64-bit референции + FK (най-вероятното staging състояние) | ✅ 003 — no-op | без промяна | 4/4 | ✅ същият checksum |
| S4 | 64-bit PK, 32-bit референции, без FK | ✅ разширява до `bigint` и добавя FK | `bigint` | 4/4 | ✅ същият checksum |
| S6 | Консистентни 32-bit PK + референции + FK | ✅ **не разширява** | `int` (непроменени) | 4/4 | ✅ същият checksum |
| S7 | `INT UNSIGNED` PK, signed `INT` референции | ✅ уеднаквява до `int unsigned` | unsigned | 4/4 | ✅ същият checksum |
| S8 | Като S7 + отрицателна референция | ⛔ отказ (по дизайн): `Refusing to reinterpret negative history IDs as unsigned` | частично | — | непроменени |
| S9 | Референции по-широки от PK | ⛔ отказ (по дизайн): `Refusing to narrow a history reference` | без промяна | — | непроменени |
| S5 | 32-bit референции, без FK, **редове-сираци** | ⛔ пада с `Mysql2 … Cannot add or update a child row` | частично (1 от 3 колони разширена) | 0/3 | ✅ непроменени; повторното пускане пада по същия начин |

Сценарии S5, S8 и S9 спират безопасно, без загуба на данни; виж R2-01. **Rollback на кода при записана миграция 3:** 1.3.20 работи с разширената схема и дава идентични резултати, а общото `rake redmine:plugins:migrate` на 1.3.20 е no-op (rc 0, миграция 3 остава).

## Тестове на автора — реален Redmine 6.1.2 / MariaDB

`RAILS_ENV=test bundle exec rails test plugins/redmine_project_percent_done/test` (seed 20687), на чиста тестова база, мигрирана със самия plugin:

**177 runs, 1240 assertions, 0 failures, 0 errors, 3 skips.**

Пропуснатите тестове (потвърдено с `-v`):

- `HistorySchemaTest#test_fresh_history_migration_is_repeatable_and_keeps_rows_and_foreign_keys` — SQLite DDL, пропуска се на MySQL по дизайн; вместо него са реалните MariaDB сценарии по-горе;
- `CoexistenceTest#test_progress_history_settings_activate_coexistence_when_available` — без PPH;
- `InvalidHierarchyTest#test_pph_adapter_preserves_new_metrics_and_evidence_without_capture` — без PPH.

## Staging install / rollback (изолирана имитация, точните команди от README_STAGING.txt)

| Стъпка | Резултат |
| --- | --- |
| Rollback от qa1 към 1.3.20 с qa2 скрипта и **изричен път** | ✅ `ROLLBACK_VERSION_OK=1.3.20`, кодът е байт по байт 1.3.20. Път `/tmp/evil.tar.gz` → `Unsafe backup path` |
| README блок 1.3.20 → qa2 | ✅ `HISTORY_SCHEMA` преди/след, миграция 003 приложена, `QA_BUILD_OK version=1.3.21 build=qa2`, `ASSETS_OK`, `AFTER_OK`, PB OK ×3, `SUCCESS`; записан е маркер за завършена инсталация |
| Повторно пускане на същия build | ✅ `IDENTICAL_BUILD_VERIFIED`, маркерът не се променя, 0 нови backup-а |
| Ръчно променен инсталиран файл + повторно пускане | ✅ `Installed checksum mismatch: …/en.yml`, exit 1, нищо не е заменено |
| Rollback по маркера (без аргумент), миграция 3 записана | ✅ `ROLLBACK_VERSION_OK=1.3.20`; резултатите на 1.3.20 са идентични с тези преди upgrade-а |
| Повторен upgrade към qa2 | ✅ `SUCCESS`; маркерът сочи backup на 1.3.20 |

## Матрица от QA_GUIDE_BG.md

| # | Сценарий | Резултат | Доказателство |
| --- | --- | --- | --- |
| 1 | NULL комбинации | ✅ | 10 невалидни задачи → `invalid_hierarchy`, тегло 0, `lft`/`rgt` непроменени |
| 2 | Смесени | ✅ | raw/display/total weight/включени редове — идентични с 1.3.20 и с qa1 (4/4 проекта); броячи 7/2/9 |
| 3 | Само невалидни | ✅ (при qa1 ⚠️) | API, UI и REST: недостъпен прогрес с причина, без 0% |
| 4 | Невалидна + изключване | ✅ | приоритет на `invalid_hierarchy`, non-progress = 3 |
| 5 | EN/BG детайли, филтър, CSV | ✅ | 26/26 проверки |
| 6 | Ограничен потребител | ✅ | private редовете са скрити в страницата и CSV; бутонът брои 6, агрегатът — 7 / 36% |
| 7 | API summary/evidence | ✅ | базовите полета съвпадат; `metrics` с трите брояча; невалиден родител с дете → `is_parent=true`, `children_count=1`, детето е включено |
| 8 | PB / PPH | ✅ PB / ⛔ PPH BLOCKED | PB: 36.4% = raw; при недостъпен прогрес няма ред за прогрес. PPH: липсва |
| 9 | Миграция 003, без collection/repair | ✅ | виж таблицата за миграциите; `collection_runs`/`snapshots` в staging имитацията остават 0 реда |

**Производителност** (Public API, 5000 задачи, 500 с NULL, медиана от 5):

| Версия | Summary | Evidence |
| --- | --- | --- |
| qa2 | 186–227 ms | 619–837 ms |
| qa1 | 220 ms | 483 ms |
| 1.3.20 | 232 ms | 560 ms |

Калкулаторът и Public API са идентични с qa1; разликата в evidence е шум на средата (вариация до 35% между последователни пускания).

---

## Нови находки

### R2-01 — P3 — потвърдена — 003 не прави предварителна проверка за редове-сираци и съобщенията не назовават колоната

- **Файл:** `db/migrate/003_align_history_reference_types.rb:12-50`.
- **Стъпки (S5):** history таблици без FK, 32-bit референции и референция към несъществуващ run/snapshot → `redmine:plugins:migrate`.
- **Реално:** 003 разширява `collection_run_id`, после `add_foreign_key` пада със суров `Mysql2::Error: Cannot add or update a child row…`. Остават 1 от 3 колони разширени и без FK, миграция 3 не е записана, а повторното пускане пада по същия начин. Данните не се губят. При S8/S9 съобщенията `Refusing …` са ясни, но без таблица и колона.
- **Вероятност за вашия staging:** ниска. Там миграция 1 е записана, т.е. старата 001 е създала FK успешно, а FK не допускат сираци. Скриптът отпечатва `SHOW CREATE TABLE` още в `before`.
- **Impact:** при ръчно ремонтирана или импортирана база ъпгрейдът спира след замяна на кода и операторът получава съобщение без насоки.
- **Поправка:** преди DDL пребройте сираците за всяка референция и спрете с ясно съобщение (таблица, колона, брой, препоръка). Добавете таблица/колона в `Refusing…`. По желание направете същата проверка в `before` режима на install скрипта, преди замяната на кода.

### R2-02 — наблюдение — повредената йерархия чупи стандартния списък със задачи на Redmine

- `/projects/ppd-invalid/issues` → **500** (`NoMethodError: undefined method '-' for nil` в `lib/redmine/nested_set/traversing.rb:42` ← `Issue#css_classes`). Това е **ядрото на Redmine**, не PPD. PPD остава устойчив и показва причината.
- Ако на staging/production се появят такива задачи, проблемът ще се види първо в списъка със задачи. Ръководството правилно забранява повреждане на реални задачи.

### R2-03 — наблюдение — REST контрактът се променя

- `GET /projects/:id/percent_done.json|xml`: при недостъпен прогрес `percent_done` и `raw_percent_done` вече са `null` (XML `nil="true"`) вместо `0`. Добавени са `progress_available` и `unavailable_reason`.
- Поведението е правилно и е документирано в ръководството, но е **несъвместимо** за клиенти, които очакват число. Преди production проверете дали има външни REST консуматори.

### R2-04 — nit — съобщение при ръчно променен файл

- При повторно пускане на идентичен build с ръчно променен файл грешката е `phase=temporary extraction and version check` (`install …sh:265`), а реално е проверка на инсталирания код. Самото `Installed checksum mismatch: <файл>` е ясно.

### Наблюдения без действие

- `001` е променена, след като вече е приложена на staging/production. Там тя няма да се изпълни отново; уеднаквяването е поверено на 003, което е правилният подход.
- След rollback маркерът за завършена инсталация остава с хеша на qa2. Това е безвредно, защото повторната проверка изисква инсталираният manifest да е qa2.
- CI workflow-ът за MariaDB/MySQL е добавен, но не е изпълнен тук.

## Обхват и ограничения

- **Не е проверено:**
  - реалният GCR staging (cPanel venv, Passenger, тема, `log/staging.log`);
  - PPH 0.7.2 адаптерът и неговите 2 теста;
  - r3-text overlay-ът (изходната версия тук е 1.3.20-r2);
  - MySQL 8.0 (само MariaDB 10.11);
  - SMTP и cron.
- **Миграциите** са тествани върху синтетични варианти на схемата. Реалното състояние на вашия staging ще се види в изхода `HISTORY_SCHEMA mode=before`.

## Приоритетен план

1. **Staging (готово за пускане):** README блокът на qa2. Запазете изхода на `HISTORY_SCHEMA before/after`, проверете PPH адаптера и snapshot с пълно evidence.
2. **Преди production:** commit и tag; решение за REST консуматорите (R2-03); проверка, че staging схемата е S3 или S6 (без сираци).
3. **Следваща версия (без блокиране):** R2-01 (предварителна проверка за сираци и по-ясни съобщения), R2-04.
