# QA доклад — redmine_project_percent_done 1.3.21 (QA build qa8)

Дата: 2026-11-28 · Пакет: `redmine_project_percent_done-1.3.21-qa-bundle-20261128-qa8.zip`

## Заключение

**Препоръка: READY WITH CONDITIONS — приема се за staging. Условие: inspect на staging да покаже `orphan_count=0` по проекти или да има одобрена процедура за сираците (R8-01). Production — след gate-овете.**

- **R7-01, R7-02 и R7-03 от qa7** са **затворени** и проверени върху Redmine 6.1.2 / MariaDB 10.11 с точната staging MyISAM схема и 300 000 issue snapshots.
- **R7-02 — миграция 004:** добавя `fk_ppd_snapshots_project (projects, CASCADE)`.
  - **9 сценария:** fresh FK не се дублира; legacy база с 003 pending или вече записана; сираци; MyISAM `projects`; съществуващ FK без cascade; unsigned `project_id`.
  - Отказите стават **преди pending 003**. Схемата и данните остават байт по байт същите при две пускания.
  - `Project#destroy` на подготвена legacy база вече изтрива историята на проекта (0 snapshots и 0 issue snapshots остават), а останалата история е непроменена. Работи и след rollback към 1.3.20.
- **R7-01 — backup файлове:**
  - без `LOCK TABLES`, убит dump процес, ENOENT, exit≠0 и празен изход → `.sql.failed`;
  - `SIGKILL` на целия процес → `.sql.partial`;
  - **нито веднъж** не остава фалшив `.sql`;
  - успешен dump → `.sql` + SHA + JSON.
- **R7-03:**
  - отделна фаза `backup preflight`;
  - `apply` върху подготвена база е no-op без dump (проверено с несъществуващ dump executable).
- **Регресия:**
  - тестовете на автора на MariaDB, 3 seed-а → **192 runs, 0 failures, 0 errors, 3 очаквани skips**;
  - браузър **46/46 + 46/46**;
  - проценти, причини и evidence — идентични с qa7 и с 1.3.20;
  - staging цикълът (qa7 → qa8, legacy → prepare → qa8, повторение, rollback при записана миграция 4, reinstall) — PASS.
- **Нови находки:**
  - **R8-01 (P2, оперативна):** при сираци по проекти — много вероятни на реалния staging/production — ъпгрейдът спира правилно, но **няма** одобрен инструмент или процедура за тях;
  - **R8-02 (nit).**

**Gate-ове преди production:**

1. Реален GCR staging с **PPH 0.7.2**.
2. **Commit и tag**.
3. REST комуникация (`null`).
4. Inspect на **production** (engines, сираци по история и по проекти).
5. Решение и процедура за R8-01, ако inspect покаже сираци.

---

## Идентичност на пакета

| Проверка | Резултат |
| --- | --- |
| `sha256sum -c SHA256SUMS-1.3.21-qa8` | ✅ 12/12 OK |
| Staging ZIP / Source ZIP спрямо вътрешните manifest-и | ✅ 105/105 и 231/231 SHA |
| `source_snapshot_sha256` | ✅ независимо преизчислен: `09D57B6A…87F82A` |
| Код в staging ZIP = source ZIP; файлове с CR | ✅ / 0 |
| Runtime спрямо qa7 | `001`, `003`, **нова `004_add_history_project_cascade.rb`**, `project_percent_done_history_database_safety.rb` (+ `README.md`). Калкулаторът, API и изгледите са непроменени |
| Произход | ⚠️ `afea85a3` + некомитнато работно дърво (`workspace-1.3.21-qa8`) |

**Преглед на кода:**

- **004** вика `project_reference_preflight!`, който проверява:
  - сираци (брой + 3 ID);
  - InnoDB за `projects` и snapshots;
  - стесняване и обхват;
  - неочакван FK (не към `projects`, не cascade, не към `id`).

  След това 004 разпознава вече съществуващ FK (fresh `fk_rails_…`), привежда типа на `project_id` и добавя `fk_ppd_snapshots_project`. `down` е необратим.
- **001 и 003** викат същия project preflight преди първия DDL.
- **Installer:** отделни фази `history reference preflight` и `backup preflight`; `after` изисква миграция 4 и реален cascade; отказва при записана 4 без cascade.
- **`write_backup!`:** `.partial` → `.sql` само при успех и непразен изход; при грешка `.failed`; отказва, ако целта съществува.

## Среда

- **Платформа:** Redmine 6.1.2, Rails 7.2.3, Ruby 3.2.3, MariaDB 10.11.14, Chrome headless.
- **Staging имитация:** потребител `deployment-account`, PB 0.1.8, изходна версия 1.3.20-r2.
- **История:** точната staging DDL (MyISAM, `utf8mb3`) със синтетични данни: 60 runs, 60 snapshots, 300 000 issue snapshots. За R8-01 са добавени 2 snapshot-а към несъществуващи проекти.

---

## R7-02 — миграция 004 (отделна база за всеки сценарий)

| # | Изходно състояние | Резултат | FK към `projects` | Схема/данни |
| --- | --- | --- | --- | --- |
| P1 | Празна база | ✅ миграции 1–4; повторно пускане — no-op | `fk_rails_…` (CASCADE), **без дубликат** | — |
| P2 | Fresh схема с 1–3 записани | ✅ 004 разпознава fresh FK | 1 (без дубликат) | данни SAME |
| P3 | Подготвена legacy база (InnoDB, без FK, 1–2 записани) | ✅ 003 + 004 | `fk_ppd_snapshots_project` (CASCADE) | данни SAME; всички референции `bigint` |
| P4 | Legacy база с 003 записана (състоянието след qa7) | ✅ само 004 | `fk_ppd_snapshots_project` (CASCADE) | — |
| P5 | Legacy + **сираци по проекти** (snapshots 101, 2040), 003 pending | ✅ отказ: `Project reference preflight failed before DDL: orphan_count=2; row_ids=[101, 2040]. No history deleted…` | — | ✅ SAME / SAME; **референциите остават `int`**, т.е. pending 003 не е пипнал нищо |
| P6 | Legacy, core `projects` е MyISAM | ✅ отказ: `projects: engine=MyISAM; InnoDB required` | — | ✅ SAME / SAME |
| P7 | Съществуващ FK към `projects` с `ON DELETE RESTRICT` | ✅ отказ: `Unexpected project foreign key; review before DDL` | без промяна | ✅ SAME / SAME |
| P8 | Неподготвена legacy MyISAM | ✅ отказ (3 × engine) | — | ✅ SAME / SAME |
| P9 | Legacy, `project_id INT UNSIGNED` срещу `projects.id INT` | ✅ привежда до `int(11)` и добавя FK | (CASCADE) | данни SAME |

**`Project#destroy`** (временен проект с 2 snapshot-а и 4 issue snapshot-а):

| База | Остатък | Останалата история |
| --- | --- | --- |
| P3, P4, P9 (legacy) | 0 / 0 | непроменена (MD5) |
| Staging имитация след qa7 → qa8 | 0 / 0 | непроменена (60 snapshots, 300 000 issue snapshots) |
| Staging имитация след rollback до **1.3.20** (миграция 4 и FK остават) | 0 / 0 | cascade-ът е в базата и работи и със стария код |

## R7-01 / R7-03 — инструмент за подготовка

| # | Сценарий | Резултат | Артефакти |
| --- | --- | --- | --- |
| 1 | Без право `LOCK TABLES` | ✅ exit 1, `Backup failed; no conversion/replacement started; failed artifact=….sql.failed` | +1 `.sql.failed`, **без `.sql`**; схема/данни SAME |
| 2 | `SIGKILL` на mariadb-dump по средата | ✅ `….sql.failed`; таблиците остават MyISAM | +1 `.sql.failed` |
| 3 | `SIGKILL` на целия prepare процес по средата на dump | ✅ остава `….sql.partial` (47 MB), **без `.sql`**; таблиците са MyISAM; работната директория в `/tmp` е почистена | +1 `.sql.partial` (документирано) |
| 4 | `write_backup!` директно: ENOENT / `/bin/false` / празен изход / съществуваща цел | ✅ `.failed` / `.failed` / `.failed` / `Backup destination exists` | — |
| 5 | Успешен `apply` | ✅ `.sql` + SHA (съвпада) + `.json`; трите таблици са конвертирани | +1 `.sql`, +1 `.json` |
| 6 | `apply` върху подготвена база с `PPD_DUMP_BIN=/nonexistent/…` | ✅ `SUCCESS: PPD history already InnoDB; no conversion or backup needed; migration 004 still required if cascade=false` | **0 нови** |
| 7 | Core `projects` е MyISAM, history е InnoDB | ✅ `apply` и installer отказват (`projects: engine=MyISAM`) преди backup | 0 нови |
| 8 | Inspect със сираци по проекти | ✅ `PROJECT_REFERENCE {"engines":{…},"orphan_count":2,"row_ids":[2041,2042],"cascade":false}`, после отказ (exit 1) | — |

## Staging цикъл (точният README блок)

| Стъпка | Резултат |
| --- | --- |
| qa7 → qa8 (миграция 3 записана, без project FK) | ✅ `STEP: history reference preflight` → `STEP: backup preflight` → 004 (0,03 s) → `AFTER_OK` → `SUCCESS`; 4 FK |
| Legacy MyISAM + сираци: inspect / apply / installer | ✅ трите отказват; кодът, backup-ите, маркерът, схемата, данните и миграциите са **идентични** |
| Legacy след recovery в QA базата → prepare → 1.3.20 → qa8 | ✅ 003 (2,54 s) + 004; съдържанието е **SAME**; 4 FK; install DB backup `.sql.gz` е валиден, без `.partial`/`.failed` |
| Повторение на идентичния build | ✅ `IDENTICAL_BUILD_VERIFIED` |
| Rollback по маркера (миграция 4 записана) | ✅ `ROLLBACK_VERSION_OK=1.3.20`; миграциите 1–4 и 4-те FK остават |
| 1.3.20 + `rake redmine:plugins:migrate` (всички plugins) | ✅ rc 0, без промяна |
| Миграция 4 записана, но FK е премахнат ръчно → install | ✅ `Recorded migration 4 but project cascade missing; approved recovery required`; състоянието е непроменено |
| Reinstall qa8 | ✅ `SUCCESS` |

## Регресия

| Проверка | Резултат |
| --- | --- |
| CI команда, чиста MariaDB тестова база, seed 222 / 28806 / 18926 | ✅ 3 × (192 runs, 1318 assertions, 0 failures, 0 errors, 3 skips) |
| `-v --seed 4242` | ✅ 0 failures; 3-те skips са очакваните (2 PPH, 1 SQLite DDL) |
| Браузър: недостъпен прогрес / пълният набор от qa1 | ✅ 46/46 / 46/46 |
| Проценти/total weight/включени редове спрямо 1.3.20; API, причини, evidence спрямо qa7 | ✅ идентични |
| Невалиден родител с реално дете | ✅ без промяна |

---

## Находки

### R8-01 — P2 — потвърдена (оперативна) — при сираци по проекти няма одобрен път напред

- **Контекст:** MyISAM не е изтривал историята на изтрити проекти, затова на реалния staging (а вероятно и на production) почти сигурно има snapshots с `project_id` към несъществуващ проект. qa8 правилно отказва навсякъде (inspect, apply, 001/003/004, installer) с `orphan_count` и до 3 ID и **нищо не изтрива**.
- **Проблем:** пакетът казва само „approved recovery required“ — няма инструмент, процедура или критерии. Операторът е блокиран, освен ако не напише SQL на ръка, което е рисково за история с FK cascade.
- **Impact:** ъпгрейдът на staging/production не може да завърши без ръчна намеса извън пакета.
- **Препоръка:**
  1. Inspect да отчита **пълния обхват**: брой snapshots **и** issue snapshots за изтрити проекти, отделните `project_id`, периоди.
  2. Отделен изричен инструмент `prepare … orphans-export` / `orphans-delete` (или документиран SQL) под същите гаранции: maintenance, `PPD_WRITERS_STOPPED=YES`, пълен backup (`.partial` → `.sql`), JSON отчет и проверка след това.
  3. Писмено решение (бизнес): изтриване на историята на изтрити проекти (както би направил cascade) или архивиране.
- **Тест:** legacy база със сираци → export/delete → inspect `orphan_count=0` → install → 4 FK.

### R8-02 — nit — потвърдена — откриването на проблемите е на стъпки

- Installer-ът при неподготвена MyISAM история отчита само engine-а. Сираците по проекти излизат едва при inspect/apply. Inspect спира с Ruby backtrace веднага след `PROJECT_REFERENCE` и не отпечатва fingerprints/`BACKUP_INVENTORY`.
- **Препоръка:** inspect да събере **всички** проверки в един отчет (engines, сираци по история и проекти, cascade, inventory) и да завърши с ясен статус (`INSPECT_BLOCKED: …`), без backtrace.

### Наблюдения без действие

- След rollback до 1.3.20 миграции 3/4 и FK остават. 1.3.20 работи с тях без проблем, включително cascade при изтриване на проект.
- `.sql.partial` при внезапно прекратяване е документиран и не е recovery backup. Препоръчително е операторът да ги трие ръчно след прозореца.
- Предишните наблюдения остават:
  - NULL `lft`/`rgt` чупи стандартния списък със задачи на ядрото на Redmine;
  - REST връща `null` при недостъпен прогрес;
  - unit тестовете за safety са със stub-ове, а реалното поведение е потвърдено тук.

## Обхват и ограничения

- **Не е проверено:** реалният GCR staging (cPanel, Passenger, тема, реални сираци и engines); PPH 0.7.2; MySQL 8.0; r3-text overlay-ът. Спирането на writers не може да се провери от скриптовете.
- **Данни:** само изолирани QA бази и синтетични данни. „Recovery“ на сираците в QA е симулиран с ръчно изтриване.

## Приоритетен план

1. **Staging:**
   1. `prepare … inspect` — проверете `PROJECT_REFERENCE.orphan_count`.
   2. Ако е 0: maintenance → `apply` → README install на qa8.
   3. Ако е >0: спрете и решете R8-01 преди ъпгрейда.
2. **Преди production:** R8-01 (процедура/инструмент); inspect на production; commit и tag; REST комуникация; CI в GitHub.
3. **По желание:** R8-02.
