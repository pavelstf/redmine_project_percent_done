# QA доклад — redmine_project_percent_done 1.3.21 (QA build qa5)

Дата: 2026-11-27 · Пакет: `redmine_project_percent_done-1.3.21-qa-bundle-20261127-qa5.zip`

## Заключение

**Препоръка: READY WITH CONDITIONS — приема се за staging. От страна на кода и тестовете няма отворени находки над nit; за production остават само процесните gate-ове.**

- **R4-01 и R4-02 от qa4** са **затворени** и проверени независимо върху Redmine 6.1.2 / MariaDB 10.11. Авторът е пуснал тестовете на SQLite, а MariaDB отчетът му е преизползван от qa4; тук пълният набор е пуснат реално на MariaDB.
- **Стабилност на тестовете:** **16 пълни пускания с различни seed-ове** — авторските 222, 28806 и 18926, още 3 през точната CI команда и 10 случайни. Всички са **180 runs, 0 failures, 0 errors, 3 очаквани skips**. Двойката файлове, която падаше при seed 2 и 6, е 8/8 зелена.
  - **Mutation проверка:** всяка от двете поправки е достатъчна **сама**, а контролата с двата стари файла възпроизвежда грешката.
  - CI командата връща exit 1 при провален тест.
- **Staging скриптове:**
  - един `STEP` за preflight;
  - rollback с липсващ, относителен или празен път се отказва с ясно съобщение **преди restore** (код, assets и маркер са непроменени);
  - многостъпковият сценарий 1.3.20 → qa5 → изричен rollback → rollback без аргумент остава на 1.3.20;
  - повредена история спира в preflight без backup;
  - повторно пускане на идентичен build → `IDENTICAL_BUILD_VERIFIED`.
- **Runtime кодът** е **байт по байт идентичен с qa4** (разлика има само в `README.md`, което е ръководството). Браузър **46/46 + 46/46**; проценти, причини и evidence — идентични с qa4 и с 1.3.20.
- **Нови находки:** само една дребна (nit).

**Gate-ове преди production (непроменени):**

1. Реален GCR staging с **PPH 0.7.2** (тук е BLOCKED: plugin-ът липсва).
2. **Commit и tag** на кода.
3. Уведомяване на REST клиентите за `null` при недостъпен прогрес.

Препоръчително е и CI workflow-ът (MariaDB 10.11 / MySQL 8.0 × 3 seed-а) да се пусне веднъж в GitHub преди tag-а.

---

## Идентичност на пакета

| Проверка | Резултат |
| --- | --- |
| `sha256sum -c SHA256SUMS-1.3.21-qa5` | ✅ 9/9 OK; SHA256SUMS `EF0A09B6…` = manifest |
| Staging ZIP `2D9F8CB0…`, 182 871 B (= проверката в скрипта) | ✅ 103/103 SHA. Хешът на manifest-а `4D6A33D1…` = зашития в скрипта |
| Source ZIP | ✅ 219/219 SHA |
| `source_snapshot_sha256` | ✅ независимо преизчислен: `DF8D05DA…57A91D` |
| Код в staging ZIP = source ZIP; файлове с CR | ✅ / 0 |
| **Runtime спрямо qa4** | ✅ идентичен (разлика само в `README.md`); `003_…rb` е байт по байт същата |
| Произход | ⚠️ `afea85a3` + некомитнато работно дърво (`workspace-1.3.21-qa5`) |

**Промени спрямо qa4:**

- **Тестове:** `history_notifier_test.rb` и `project_percent_done_invalid_hierarchy_controller_test.rb`.
- **CI:** `.github/workflows/redmine-databases.yml` (цикъл по 3 seed-а).
- **Нов скрипт:** `scripts/run_qa_seeded_tests.ps1` (Windows; не е изпълняван тук).
- **Скриптове:** install (един STEP), rollback (абсолютен път, `Backup file not found`).

## Среда

Същата като за qa1–qa4:

- **Платформа:** Redmine 6.1.2, Rails 7.2.3, Ruby 3.2.3, MariaDB 10.11.14, Chrome headless.
- **Имитация на staging хоста:** потребител `deployment-account`, същите пътища, PB 0.1.8.
- **Тестова база:** чиста MariaDB, мигрирана със самия plugin (без заобикаляния).

---

## R4-01 — стабилност на тестовете (MariaDB)

| Пускане | Резултат |
| --- | --- |
| `rails test … --seed 222` / `28806` / `18926` | ✅ 3 × (180 runs, 1267 assertions, 0 failures, 0 errors, 3 skips) |
| Точната CI команда (`ruby -Itest -e 'Dir[…].each { require }' -- --seed N`) за 222 / 28806 / 18926 | ✅ 3 × същото; `Run options: --seed N` потвърждава подадения seed |
| 10 допълнителни seed-а (1, 7, 42, 99, 1234, 5555, 31337, 65535, 777777, 2026) | ✅ 10 × 0 failures |
| Само двата засегнати файла, seed 1–8 (в qa4 падаха 2 и 6) | ✅ 8/8 (6 runs, 52 assertions, 0 failures) |

**Mutation проверка (seed 2 и 6, само двата файла):**

| Notifier тест | Controller тест | Резултат |
| --- | --- | --- |
| qa4 (стар) | qa5 (възстановява locale) | ✅ 0 failures |
| qa5 (явно `:en`, изпращане под `bg`) | qa4 (оставя `bg`) | ✅ 0 failures |
| qa4 | qa4 (контрола) | ❌ 1 failure и при двата seed-а — дефектът се възпроизвежда |

**CI exit code:** с временен QA-only провален тест цикълът от workflow-а под `set -e` спира с exit 1 (181 runs, 1 failure). Тестовата директория е възстановена до qa5 и сверена с `diff`.

Трите skips са очаквани: 2 без PPH и 1 SQLite DDL тест, пропуснат на MySQL.

## R4-02 — скриптове

| # | Сценарий | Резултат | Код / assets / маркер |
| --- | --- | --- | --- |
| 1 | qa4 → qa5 (точният README блок) | ✅ `SUCCESS`; **1** ред `STEP: history reference preflight` (в qa4 бяха 2) | маркерът сочи backup на qa4 (очаквано при update) |
| 2 | Повторение на идентичния build | ✅ `IDENTICAL_BUILD_VERIFIED` | без промяна |
| 3 | Rollback с несъществуващ абсолютен път | ✅ exit 1, `Backup file not found: …` | без промяна (md5 на кода и assets) |
| 4 | Rollback с относителен път (`redmine_…tar.gz`, `./plugins/…`) | ✅ exit 1, `Absolute backup path required: …` | без промяна |
| 5 | Rollback с празен аргумент `''` | ✅ exit 1, `Absolute backup path required:` | без промяна |
| 6 | Изричен rollback qa5 → 1.3.20 | ✅ `ROLLBACK_MARKER_UPDATED=… version=1.3.20` | 1.3.20 |
| 7 | Rollback без аргумент | ✅ остава 1.3.20; 0 разлики спрямо оригиналните файлове | 1.3.20 |
| 8 | 1.3.20 → qa5 с повредена история (сираци в редове 7 и 9) | ✅ exit 1, `phase=history reference preflight`, `orphan_count=2; row_ids=[7, 9]`, 1 STEP, **0 нови DB backup-а** | без промяна |
| 9 | Същото след recovery в QA базата | ✅ `HISTORY_PREFLIGHT_OK` … `SUCCESS`; процентите за проекти 5, 6 и 7 са без промяна | qa5, маркерът сочи 1.3.20 |
| 10 | Rollback без аргумент при **липсващ маркер** | ✅ exit 1 (безопасно), но без човешко съобщение (виж R5-01) | без промяна |

## Миграции — кратка повторна проверка (003 е идентична с qa4)

| # | Сценарий | Резултат |
| --- | --- | --- |
| S1 | Празна база | ✅ 1, 2, 3; 4 FK |
| S4 | 32-bit референции без FK → разширяване | ✅ `bigint`, 4 FK, данните са същите |
| S12 | Комбиниран отказ (сирак @100, отрицателна @101, сирак @1003) | ✅ `row_ids=[100]`, `[101]`, `[1003]`; схемата и данните са същите |

Пълната матрица от qa4 (8 сценария за отказ, 6 успешни пътя, 1 000 003 реда) остава валидна, защото файлът е идентичен.

## Регресия

| Проверка | Резултат |
| --- | --- |
| Браузър: недостъпен прогрес (5 проекта × Overview/sidebar/детайли × EN/BG, JSON/XML, ограничен потребител) | ✅ 46/46 |
| Браузър: пълният набор от qa1 (броячи, филтри, CSV, private, API, PB) | ✅ 46/46 |
| Проценти/total weight/включени редове спрямо 1.3.20 | ✅ идентични |
| API, причини, evidence спрямо qa4 | ✅ идентични |
| Невалиден родител с реално дете | ✅ `invalid_hierarchy`, `is_parent=true`, `children_count=1`, историята не е пипната |

---

## Находки

### R5-01 — nit — потвърдена — rollback без аргумент при липсващ маркер няма човешко съобщение

- **Файл:** `ppd-staging-rollback-1.3.21-qa5.sh:28` (`test -f "$MARKER"`).
- **Реално:** `ERROR: staging rollback phase=staging root and backup validation line=28 exit=1`. Отказът е безопасен; кодът и маркерът не се пипат.
- **Поправка:** `test -f "$MARKER" || { echo "Rollback marker not found: $MARKER — pass an absolute backup path" >&2; exit 1; }`, по аналогия с новото `Backup file not found`.

### Наблюдения без действие

- `scripts/run_qa_seeded_tests.ps1` е за Windows и не е изпълняван тук. Еквивалентните Linux команди с трите seed-а са проверени по-горе.
- CI workflow-ът не е изпълнен в GitHub, а е емулиран локално на MariaDB 10.11 (без MySQL 8.0).
- Предишните наблюдения остават:
  - задачи с NULL `lft`/`rgt` чупят стандартния списък със задачи на ядрото на Redmine;
  - разширяване на голяма история пресъздава таблицата (~12 s за 1 милион реда);
  - при недостъпен прогрес REST връща `null` — контрактът се променя.

## Обхват и ограничения

- **Не е проверено:** реалният GCR staging (cPanel venv, Passenger, тема); PPH 0.7.2 и неговите 2 теста; MySQL 8.0; r3-text overlay-ът (изходната версия тук е 1.3.20-r2).
- **История:** сценариите с повредена история са само в изолирани QA бази.

## Приоритетен план

1. **Staging:** пуснете README блока на qa5. Изисквайте `HISTORY_PREFLIGHT_OK`, `AFTER_OK` и `SUCCESS` и запазете `HISTORY_SCHEMA before/after`. Проверете PPH адаптера и snapshot с пълно evidence.
2. **Преди tag-а:** пуснете CI workflow-а в GitHub (MariaDB и MySQL × 3 seed-а).
3. **Преди production:** commit и tag; комуникация към REST консуматорите.
4. **По желание:** R5-01.
