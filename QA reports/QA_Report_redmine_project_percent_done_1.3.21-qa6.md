# QA доклад — redmine_project_percent_done 1.3.21 (QA build qa6)

Дата: 2026-11-27 · Пакет: `redmine_project_percent_done-1.3.21-qa-bundle-20261127-qa6.zip`

## Заключение

**Препоръка: READY WITH CONDITIONS — приема се за staging. Отворени технически находки няма. За production остават само процесните gate-ове.**

- **R5-01 от qa5** е **затворена**. Rollback без аргумент при липсващ маркер спира с ясно съобщение, преди restore. Кодът и assets не се променят и маркер не се създава. След това нормалният rollback с абсолютен път работи и създава маркера отново.
- **Runtime кодът** е **байт по байт идентичен с qa5 и qa4** (разлика само в `README.md` = ръководството). Тестовете също са непроменени.
- **Регресия:**
  - трите CI seed-а (222, 28806, 18926) + seed 2, 6 и 4242 на **реална MariaDB** → 6 × **180 runs, 0 failures, 0 errors, 3 очаквани skips**;
  - браузър **46/46 + 46/46**;
  - проценти, причини и evidence — идентични с qa5 и с 1.3.20;
  - Project Budget — OK.
- **Staging цикълът** е повторен изцяло:
  - qa5 → qa6;
  - повторение на идентичния build;
  - изричен rollback към 1.3.20 → rollback без аргумент (остава 1.3.20);
  - повредена история → отказ в preflight без backup;
  - 1.3.20 → qa6.

  Всички стъпки са PASS.
- **Нови находки:** няма.

**Gate-ове преди production (непроменени):**

1. Реален GCR staging с **PPH 0.7.2** (тук е BLOCKED: plugin-ът липсва).
2. **Commit и tag** на кода (сега е некомитнато работно дърво `workspace-1.3.21-qa6`).
3. Уведомяване на REST клиентите за `null` при недостъпен прогрес.

Препоръка: пуснете CI workflow-а в GitHub (MariaDB/MySQL × 3 seed-а) преди tag-а.

---

## Идентичност на пакета

| Проверка | Резултат |
| --- | --- |
| `sha256sum -c SHA256SUMS-1.3.21-qa6` | ✅ 9/9 OK; SHA256SUMS `1B203EF7…` = manifest |
| Staging ZIP / Source ZIP спрямо вътрешните manifest-и | ✅ 103/103 и 219/219 SHA |
| `source_snapshot_sha256` | ✅ независимо преизчислен: `4108C5B4…B6F2A2` |
| Код в staging ZIP = source ZIP; файлове с CR | ✅ / 0 |
| **Runtime спрямо qa5** | ✅ идентичен (разлика само в `README.md`) |
| **Source спрямо qa5** | промени само в документацията (`CHANGELOG`, `HANDOFF`, `README`, `TESTING_LOG`, `docs/…`) и скриптовете (`build_qa_1_3_21.py`, `run_qa_seeded_tests.ps1`, `test_operator_workflow.py`); `test/` е непроменена |
| Install скрипт спрямо qa5 | само зашитите хешове и размер на новия build |
| Rollback скрипт спрямо qa5 | един ред: `test -f "$MARKER" \|\| { echo "Rollback marker not found: … - pass an absolute backup path"; exit 1; }` |

## R5-01 — липсващ маркер

| # | Сценарий | Резултат |
| --- | --- | --- |
| 1 | Rollback без аргумент, маркерът е премахнат | ✅ exit 1: `Rollback marker not found: <deployment path> - pass an absolute backup path`. Кодът (md5), assets (md5) и липсата на маркер са **непроменени** |
| 2 | Веднага след това: rollback с абсолютен път до реален backup | ✅ `ROLLBACK_VERSION_OK`, `ROLLBACK_MARKER_UPDATED=…`, `SUCCESS`; кодът е възстановен до съдържанието на backup-а (md5 съвпада), маркерът е създаден отново |

## Staging цикъл (точният README блок, изолирана имитация)

| # | Стъпка | Резултат | Състояние |
| --- | --- | --- | --- |
| 1 | qa5 → qa6 | ✅ `HISTORY_PREFLIGHT_OK`, `QA_BUILD_OK build=qa6`, `AFTER_OK`, `SUCCESS`; 1 STEP за preflight | qa6; assets без промяна (CSS непроменен) |
| 2 | Повторение на идентичния build | ✅ `IDENTICAL_BUILD_VERIFIED` | без промяна |
| 3 | Изричен rollback → 1.3.20 | ✅ `ROLLBACK_MARKER_UPDATED=… version=1.3.20` | 1.3.20 |
| 4 | Rollback без аргумент | ✅ остава 1.3.20; 0 разлики спрямо оригиналните файлове | 1.3.20 |
| 5 | Повредена история (сирак в ред 7) → install | ✅ exit 1, `phase=history reference preflight`, `orphan_count=1; row_ids=[7]`, 0 нови DB backup-а | без промяна |
| 6 | 1.3.20 → qa6 след recovery в QA базата | ✅ `SUCCESS`; процентите за проекти 5, 6 и 7 са без промяна; PB OK ×3 | qa6, маркерът сочи 1.3.20 |

## Регресия

| Проверка | Резултат |
| --- | --- |
| CI командата (`ruby -Itest -e … -- --seed N`), seed 222 / 28806 / 18926, чиста MariaDB тестова база | ✅ 3 × (180 runs, 1267 assertions, 0 failures, 0 errors, 3 skips) |
| `rails test`, seed 2 / 6 (бивши проблемни подредби) / 4242 | ✅ 3 × същото |
| Браузър: недостъпен прогрес (5 проекта × Overview/sidebar/детайли × EN/BG, JSON/XML, ограничен потребител) | ✅ 46/46 |
| Браузър: пълният набор от qa1 (броячи, филтри, CSV, private, API, PB) | ✅ 46/46 |
| Проценти/total weight/включени редове спрямо 1.3.20 | ✅ идентични |
| API, причини и evidence спрямо qa5 | ✅ идентични |

Миграциите (`001`–`003`) са байт по байт като в qa4/qa5, затова пълната матрица от qa4 и проверката в qa5 остават валидни: 6 успешни пътя, 8 сценария за отказ с атомарност, 1 000 003 реда.

---

## Находки

**Нови: няма.**

### Наблюдения без действие (непроменени)

- Задачи с NULL `lft`/`rgt` чупят стандартния списък със задачи на **ядрото** на Redmine (грешка 500), не на PPD.
- Разширяване на голяма история пресъздава таблицата (~12 s за 1 милион реда). Вероятно няма да е нужно на вашия staging.
- При недостъпен прогрес REST връща `null` — контрактът се променя.
- `run_qa_seeded_tests.ps1` (Windows) не е изпълняван. Еквивалентните Linux команди са проверени.

## Обхват и ограничения

- **Не е проверено:** реалният GCR staging (cPanel venv, Passenger, тема); PPH 0.7.2 и неговите 2 теста; MySQL 8.0; r3-text overlay-ът (изходната версия тук е 1.3.20-r2).
- **История:** сценариите с повредена история са само в изолирани QA бази.

## Приоритетен план

1. **Staging:** пуснете README блока на qa6. Изисквайте `HISTORY_PREFLIGHT_OK`, `AFTER_OK` и `SUCCESS` и запазете `HISTORY_SCHEMA before/after`. Проверете PPH адаптера и snapshot с пълно evidence.
2. **Преди tag-а:** CI workflow-ът в GitHub (MariaDB 10.11 и MySQL 8.0 × 3 seed-а).
3. **Production:** commit и tag на точно този код; комуникация към REST консуматорите; production ъпгрейд с README блока на тагнатия build.
