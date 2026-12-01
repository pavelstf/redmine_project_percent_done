# QA доклад — redmine_project_percent_done 1.3.21 (QA build qa7)

Дата: 2026-11-28 · Пакет: `redmine_project_percent_done-1.3.21-qa-bundle-20261128-qa7.zip`

## Заключение

**Препоръка: READY WITH CONDITIONS — приема се за staging, но само по документираната процедура: inspect → maintenance → apply → install. Production — след gate-овете и решение по R7-02.**

**MyISAM защитата работи.** Проверено е върху Redmine 6.1.2 / MariaDB 10.11 с **точната staging схема** (`legacy_myisam_schema.sql`) и синтетични данни (300 000 issue snapshots):

- qa6 кодът върху fixture-а възпроизвежда **точно** реалната грешка от staging. Fixture-ът отговаря на реалността.
- Migration 003 и installer-ът **отказват преди DDL, backup и замяна на кода** във всички варианти, а схема, данни и маркер остават байт по байт същите. Вариантите са: оригинално MyISAM състояние; частичното състояние след qa6; смесени engines (включително след прекъснат apply); Aria.
- **Инструментът за подготовка:**
  - inspect е само за четене;
  - apply изисква `PPD_WRITERS_STOPPED=YES` и прави backup с `--lock-tables`, който се възстановява напълно;
  - отказва при липса на `LOCK TABLES`, преди да конвертира;
  - **прекъсване насред ALTER** → inspect показва точното смесено състояние, повторен apply довършва;
  - `SHOW CREATE TABLE` е идентичен с оригиналния освен `ENGINE` (колони, индекси, `AUTO_INCREMENT`, `utf8mb3` collation), съдържанието е непроменено.
- **След подготовката** стандартният install минава: 003 разширява референциите и добавя 3 FK, съдържанието е непроменено.
- **Backup preflight:** при друга MyISAM таблица в базата transactional режимът отказва; `locked` изисква флага; неизвестен режим отказва; `locked` + флаг → `SUCCESS` с dump, който се възстановява напълно.

**Регресия:**

- тестовете на автора на MariaDB, 3 seed-а → 185 runs, 0 failures, 0 errors, 3 очаквани skips;
- браузър **46/46 + 46/46**;
- проценти, причини и evidence — идентични с qa6 и с 1.3.20;
- rollback, повторение и липсващ маркер — PASS.

**Нови находки:**

- **R7-02 (P2, наследено от MyISAM ерата, не е регресия):** на подготвената legacy база липсва FK `project_id → projects ON DELETE CASCADE`. Изтриване на проект оставя осиротели snapshots и issue snapshots, включително темите на задачите. На fresh инсталация се изтриват.
- **R7-01 (P3):** неуспешен backup оставя непълен `.sql` файл, който изглежда като истински backup.
- **R7-03 (nit).**

**Gate-ове преди production:**

1. Реален GCR staging с **PPH 0.7.2** (тук е BLOCKED).
2. **Commit и tag** на кода.
3. Уведомяване на REST клиентите за `null`.
4. **Ново:** inspect на **production** (engines на history таблиците и на `projects`) и решение по R7-02.

> Бележка за покритието: в qa2–qa6 тествах само InnoDB схеми и MyISAM сценарият на реалния staging не беше покрит. В qa7 той е добавен изрично и е проверен в дълбочина.

---

## Идентичност на пакета

| Проверка | Резултат |
| --- | --- |
| `sha256sum -c SHA256SUMS-1.3.21-qa7` | ✅ 12/12 OK (включително INNODB документа и двата prepare скрипта); външният manifest е консистентен |
| Staging ZIP / Source ZIP спрямо вътрешните manifest-и | ✅ 104/104 и 226/226 SHA |
| `source_snapshot_sha256` | ✅ независимо преизчислен: `789278E1…94F202` |
| Код в staging ZIP = source ZIP; файлове с CR | ✅ / 0 |
| Runtime спрямо qa6 | `001`, `003`, нов `lib/project_percent_done_history_database_safety.rb` (+ `README.md`). Калкулаторът, API и изгледите са непроменени |
| Произход | ⚠️ `afea85a3` + некомитнато работно дърво (`workspace-1.3.21-qa7`) |

## Среда

- **Платформа:** Redmine 6.1.2, Rails 7.2.3, Ruby 3.2.3, MariaDB 10.11.14, Chrome headless.
- **Staging имитация:** потребител `deployment-account`, същите пътища, PB 0.1.8, изходна версия 1.3.20-r2.
- **History таблиците** са заменени с **точната staging DDL** (MyISAM, `utf8mb3`, `bigint` PK, `int` референции, без FK, `AUTO_INCREMENT` 137 / 2101 / 413187) и синтетични данни: 60 runs, 60 snapshots, 300 000 issue snapshots с кирилица.

---

## 1. Отказ при неподготвена MyISAM история

### Migration 003 директно (отделна база за всеки сценарий, две пускания)

| # | Състояние | Отчет | Схема/данни 1-во / 2-ро | Миграция 3 |
| --- | --- | --- | --- | --- |
| R | **qa6 кодът** върху точния fixture | `History foreign key missing after migration: …collection_run_id` + `collection_run_id` разширена до `bigint` — **същото като на реалния staging** | — | не е записана |
| M1 | Точният fixture (оригинал) | `History engine preflight failed before DDL`: 3 × `engine=MyISAM; InnoDB required` | ✅ SAME / SAME | не е записана |
| M2 | Частичното състояние след qa6 (`collection_run_id` е `BIGINT`) | същото | ✅ SAME / SAME (без стесняване) | не е записана |
| M3 | Смесени: issue_snapshots InnoDB, другите MyISAM | 2 × MyISAM | ✅ SAME / SAME | не е записана |
| M4 | Неизвестен engine (runs=Aria) | `engine=Aria` + 2 × MyISAM | ✅ SAME / SAME | не е записана |

### Fresh 001

| # | Състояние | Резултат |
| --- | --- | --- |
| F1 | `SET GLOBAL default_storage_engine=MyISAM`, празна база | ✅ трите таблици са **InnoDB**, 4 FK, миграции 1–3 |
| F2 | Core таблицата `projects` е MyISAM | ✅ отказ `projects: engine=MyISAM; InnoDB required`; 0 създадени таблици |
| F3 | Частични MyISAM таблици без записани миграции | ✅ отказ; съществуващата схема е непроменена |

### Installer (точният README блок, staging имитация на 1.3.20)

| Състояние | Резултат | Код / backup-и / маркер / схема / данни / миграции |
| --- | --- | --- |
| Оригинално MyISAM | ✅ exit 1, `phase=history reference preflight`, 3 × `engine=MyISAM` | **идентични** (DB backup-и 17 → 17) |
| Смесено (след прекъснат apply) | ✅ exit 1, `issue_snapshots: engine=MyISAM` | идентични |

## 2. Инструмент за подготовка (`ppd-staging-prepare-innodb-qa7.sh`)

| # | Сценарий | Резултат |
| --- | --- | --- |
| 1 | `inspect` | ✅ exit 0; `PREPARE_TABLE … engine=MyISAM fingerprint={rows, sha256}` за трите таблици; `BACKUP_INVENTORY`; `SUCCESS: … database unchanged`; състоянието е непроменено |
| 2 | `apply` без `PPD_WRITERS_STOPPED` / с `=yes` (малки букви) | ✅ отказ „Stop all DB writers … PPD_WRITERS_STOPPED=YES“ |
| 3 | `apply` без право `LOCK TABLES` | ✅ `Access denied … when using LOCK TABLES` → `Backup failed; no conversion started`; схемата и данните са непроменени. ⚠️ остава непълен файл `ppd-innodb-before-…sql` (872 B) — **R7-01** |
| 4 | **Прекъсване:** `KILL CONNECTION` на `ALTER … issue_snapshots ENGINE=InnoDB` (300 000 реда) | ✅ `PREPARATION_STOPPED: … Lost connection …; backup=…`; runs и snapshots са InnoDB, issue_snapshots остава MyISAM; JSON отчетът `completed=[runs, snapshots]`; `AUTO_INCREMENT` е запазен; inspect fingerprints = оригиналните |
| 5 | Повторен `apply` (възобновяване) | ✅ нов backup, `CONVERTED …issue_snapshots`, `SUCCESS: … content verified; migration 003 not run` |
| 6 | Сравнение с оригинала (от backup-а) | ✅ `SHOW CREATE TABLE` е **идентичен освен ENGINE**: колони, null/default, индекси (включително `fk_ppd_snapshots_official_run`), `AUTO_INCREMENT=137/2101/413187`, `utf8mb3_general_ci`. Съдържанието (XOR-CRC) е еднакво |
| 7 | `apply` върху вече подготвена база | ✅ idempotent: `SUCCESS` без конверсии (но с нов пълен backup — R7-03) |
| 8 | Restore на първия пълен MyISAM backup в отделна база | ✅ 61/61 таблици; 300 000 / 60 / 5030 реда; SHA-256 съвпада с отпечатания; таблиците се възстановяват като MyISAM |
| 9 | Стандартният install след подготовката | ✅ `BACKUP_PREFLIGHT_OK`, `HISTORY_PREFLIGHT_OK`, 003 (2,95 s), `AFTER_OK`, `SUCCESS`; референции `bigint`, **3 FK**; съдържанието е **SAME**; `AUTO_INCREMENT` е запазен |

## 3. Backup preflight (друга MyISAM таблица в базата: `custom_fields_roles`)

| Режим | Резултат | Състояние |
| --- | --- | --- |
| По подразбиране (transactional) | ✅ exit 1: `Backup preflight refused before code replacement: non-InnoDB tables custom_fields_roles=MyISAM. Use locked mode only after stopping ALL database writers.` | непроменено |
| `PPD_BACKUP_MODE=locked` без флаг | ✅ exit 1: `Locked backup requires PPD_WRITERS_STOPPED=YES (web, cron, workers, external writers)` | непроменено |
| `PPD_BACKUP_MODE=fast` | ✅ exit 1: `Unknown PPD_BACKUP_MODE=fast` | непроменено |
| `locked` + `PPD_WRITERS_STOPPED=YES` (документираната команда) | ✅ `SUCCESS`. Dump с 61 × `LOCK TABLES`, без `START TRANSACTION`. Restore в отделна база: 61/61 таблици, MyISAM таблицата остава MyISAM, 300 000 реда | qa7 |

## 4. Регресия

| Проверка | Резултат |
| --- | --- |
| CI команда, чиста MariaDB тестова база, seed 222 / 28806 / 18926 | ✅ 3 × (185 runs, 1286 assertions, 0 failures, 0 errors, 3 skips); тестовата база е създадена като InnoDB |
| `-v --seed 4242` | ✅ 0 failures; 5/5 нови `HistoryDatabaseSafetyTest` минават; 3-те skips са очакваните |
| Повторение на идентичния build | ✅ `IDENTICAL_BUILD_VERIFIED` |
| Rollback по маркера → 1.3.20 | ✅ 0 разлики спрямо оригиналните файлове |
| Rollback при липсващ маркер | ✅ `Rollback marker not found … pass an absolute backup path` |
| Финален reinstall (transactional) | ✅ `SUCCESS` |
| Браузър: недостъпен прогрес / пълният набор от qa1 | ✅ 46/46 / 46/46 |
| Проценти/total weight/включени редове спрямо 1.3.20; API, причини, evidence спрямо qa6 | ✅ идентични |

---

## Находки

### R7-02 — P2 — потвърдена, наследена от MyISAM ерата (не е регресия на qa7) — на legacy база липсва FK `project_id → projects`

- **Файлове:** `003_align_history_reference_types.rb` (`REFERENCES` съдържа само трите history референции); `001` създава `fk_rails_… (project_id) ON DELETE CASCADE` само при fresh инсталация. Приложението **разчита на този cascade**: `Project` няма `dependent` за PPD snapshots.
- **Стъпки:**
  1. Legacy MyISAM → prepare → install qa7 (точно процедурата за staging).
  2. Създайте проект със snapshot и issue snapshot.
  3. `Project#destroy`.
- **Очаквано:** като при fresh инсталация — history-то на изтрития проект се изтрива.
- **Реално:**

  | База | FK след install | След `Project#destroy` |
  | --- | --- | --- |
  | Подготвена legacy база | 3 (без `projects`) | `snapshots_left=1, issue_snapshots_left=1` |
  | Fresh база | 4 | `0 / 0` |

  `RetentionCleaner` не ги почиства. Preflight-ът не проверява сираци по `project_id`, които на staging вероятно вече съществуват от изтрити в миналото проекти.
- **Impact:**
  - данни (включително темите на задачите) на изтрити проекти остават в историята;
  - схемата на legacy и fresh инсталациите се разминава;
  - бъдещо добавяне на FK ще изисква почистване.
- **Поправка (за решение):**
  - (а) нова миграция `004` за `project_id → projects`, със същия engine/orphan preflight; изисква `projects` да е InnoDB — проверете production/staging;
  - или (б) почистване на ниво приложение (hook при изтриване на проект), независимо от engine-а.

  И в двата случая inspect трябва да брои сираците по `project_id`.
- **Тест:** `Project#destroy` на подготвена legacy база → 0 оставащи history реда.

### R7-01 — P3 — потвърдена — неуспешен backup в prepare оставя непълен `.sql` с име на истински backup

- **Файл:** `ppd-staging-prepare-innodb-qa7.rb` (`File.open(backup, …EXCL…)` + `abort` при неуспех).
- **Реално:** без `LOCK TABLES` остава `ppd-innodb-before-20261128T160725Z-1306.sql` (872 B, само header), без `.json` и без SHA. Конверсия не започва (правилно), но файлът изглежда като валиден backup.
- **Поправка:** пишете в `….sql.partial` и преименувайте само при успех; при неуспех преименувайте на `….sql.failed` или изтрийте и го отпечатайте.

### R7-03 — nit — потвърдена

- Отказът на **backup** preflight се отчита като `phase=history reference preflight` (и двете проверки са в един `rails runner`). Самото съобщение е ясно.
- Повторен `apply` върху вече подготвена база (всичко InnoDB) прави нов **пълен** locked backup (~49 MB тук). При голяма staging база това е излишно време с locks; може да се пропуска, когато няма какво да се конвертира.

### Наблюдения без действие

- **Fresh инсталация** на Redmine с MyISAM `projects` се отказва по дизайн (F2). Инструментът конвертира само history таблиците. Ако core таблиците на някоя среда са MyISAM, R7-02(а) не е възможна без отделно решение.
- Unit тестовете за database safety са със stub-ове. Реалното поведение е потвърдено от сценариите тук и от native отчета на автора (MariaDB 10.6).
- Предишните наблюдения остават:
  - NULL `lft`/`rgt` чупи стандартния списък със задачи на ядрото на Redmine;
  - при недостъпен прогрес REST връща `null`;
  - `run_qa_seeded_tests.ps1` не е изпълняван.

## Обхват и ограничения

- **Не е проверено:** реалният GCR staging (cPanel venv, Passenger, тема, реални engines на core таблиците и реални сираци); PPH 0.7.2; MySQL 8.0; r3-text overlay-ът. Не е проверено и спирането на writers — скриптовете **не могат** да го проверят и разчитат на оператора.
- **Данни:** всички сценарии са в изолирани QA бази със синтетични данни.

## Приоритетен план

1. **Staging (maintenance прозорец):**
   1. `prepare … inspect` — запазете изхода и проверете за сираци.
   2. Спрете **всички** writers.
   3. `PPD_WRITERS_STOPPED=YES prepare … apply`.
   4. README install на qa7, или `PPD_BACKUP_MODE=locked PPD_WRITERS_STOPPED=YES …`, ако inspect покаже други MyISAM таблици.
   5. Изисквайте `HISTORY_PREFLIGHT_OK`, `BACKUP_PREFLIGHT_OK`, `AFTER_OK` и `SUCCESS`; проверете PPH и пълно evidence.
2. **Преди production:** решение по R7-02; inspect на production (engines и сираци); commit и tag; REST комуникация; CI в GitHub.
3. **Следваща версия:** R7-01, R7-03.
