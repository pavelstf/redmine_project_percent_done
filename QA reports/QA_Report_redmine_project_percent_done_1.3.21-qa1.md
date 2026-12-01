# QA доклад — redmine_project_percent_done 1.3.21 (QA build qa1, PPD-N-01)

Дата: 2026-11-26 · Пакет: `redmine_project_percent_done-1.3.21-qa-bundle-20261126-qa1.zip`

## Заключение

**Препоръка: READY WITH CONDITIONS — приема се за staging. За production — след условията по-долу.**

- **Промяната PPD-N-01 е коректна.** Задачите с NULL `lft` и/или `rgt` вече имат причина `invalid_hierarchy`. Броячите са разделени (invalid + valid parent = legacy). Raw, display и total weight са **идентични** с 1.3.20 във всички 4 тестови проекта.
- **Staging скриптовете работят.** Пуснах точния блок от `README_STAGING.txt` в изолирана имитация на staging хоста (същите пътища и потребител, MariaDB): **SUCCESS** при инсталация, rollback и повторна инсталация.
- **Регресии спрямо 1.3.20 няма.**
- **Новото спрямо предишните доклади:** този път всичко е пуснато в **реален Redmine 6.1.2 върху MariaDB 10.11**, а за 1.3.20-r2 тези проверки бяха BLOCKED. Затова излязоха наяве две **наследени** находки ниво P2, които не идват от 1.3.21:
  - PPD-21-01: fresh миграция върху MariaDB/MySQL пада;
  - PPD-21-02: при недостъпен прогрес UI и REST показват 0%.

**Условия за production:**

1. Решение за PPD-21-02. Или се поправи, или изрично се приеме и критерий 3 в ръководството се коригира, защото в UI той не е изпълнен.
2. Проверка на PPH адаптера на staging с реален PPH 0.7.2. Тук е BLOCKED: plugin-ът липсва.
3. Commit и tag на кода. Сега е некомитнат snapshot (`no new Git commit/tag implied`), докато 1.3.20-r2 беше от записан tag.
4. Проверка `SHOW CREATE TABLE` на трите history таблици на staging/production (виж PPD-21-01).

---

## Идентичност на пакета

| Проверка | Резултат |
| --- | --- |
| `sha256sum -c SHA256SUMS-1.3.21-qa1` | ✅ 7/7 OK. SHA на самия SHA256SUMS = `73E512AB…` съвпада с външния `QA_MANIFEST.json` |
| Staging ZIP (`8A5120B4…`, 173 990 B — размерът съвпада с проверката в скрипта) | ✅ 102 файла + manifest; 102/102 SHA съвпадат с вътрешния manifest |
| Source ZIP (`553BFA47…`) | ✅ 213 файла + manifest; 213/213 SHA съвпадат |
| `source_snapshot_sha256` (по алгоритъма в `scripts/build_qa_1_3_21.py`) | ✅ независимо преизчислен: `9E36AE15…0E409` |
| Код в staging ZIP = код в source ZIP | ✅ идентичен. `README.md` в staging ZIP е `docs/QA_1.3.21_BG.md` по дизайн |
| Текстови файлове с CR | ✅ 0 |
| Версия / алгоритъм / договор | 1.3.21 / 1.2 / public contract 1.0 / evidence schema 1.0 |
| Произход | ⚠️ `afea85a3` + некомитнато работно дърво (`workspace-1.3.21-qa1`), без tag |

**Runtime разлика спрямо 1.3.20-r2:** 6 Ruby/ERB файла и 50 локала.

| Файл | Промяна |
| --- | --- |
| `project_progress_calculator.rb` | нов набор `@invalid_hierarchy_issue_ids`, нова причина, 2 брояча |
| `calculation_result.rb`, `public_api/v1.rb`, `public_api/v1/result.rb` | новите полета |
| `show.html.erb` | 2 нови реда в обобщението и нов филтър-бутон |
| `project_percent_done.rb` | версия |

Миграции, assets, контролери и маршрути са **непроменени**. В 50/50 локала има 4-те нови ключа; EN/BG имат по 322 ключа.

## Среда

- **Платформа:** Redmine 6.1.2, Rails 7.2.3, Ruby 3.2.3, **MariaDB 10.11.14**, WEBrick, Chrome headless.
- **Имитация на staging:** потребител `deployment-account`, корен `<deployment path>`, venv обвивка на същия път. Изходна версия **PPD 1.3.20-r2** (без r3-text локализационния overlay, който нямам), **Project Budget 0.1.8** с включен прогрес, отделна база `rilw_ppd`. PPH не е наличен.
- **Данни** (синтетични):

  | Проект | Съдържание |
  | --- | --- |
  | ppd-mixed | валидни листа 2 ч.@50% и 6 ч.@100%, родител с дете в същия проект, родител с дете в ppd-other, трите NULL комбинации, NULL + Rejected статус, NULL + Support тракер, NULL без оценка, валидни non-progress задачи, private лист и private невалидна задача, тема `=HYPERLINK(…)` |
  | ppd-other | cross-project детето и един лист |
  | ppd-invalid | само 3 невалидни задачи |
  | ppd-control | 87,5% контрол |
  | ppd-invparent | невалиден родител с реално дете |
  | ppd-perf | 5000 задачи, 500 от тях с NULL |

- **Настройки:** non-progress статус Rejected, non-progress тракер Support, REST API включен.
- **Роли:** admin и `ppddev` (Developer, `issues_visibility=default` — не вижда чужди private задачи).

---

## Матрица от QA_GUIDE_BG.md

| # | Сценарий | Резултат | Доказателство |
| --- | --- | --- | --- |
| 1 | NULL/NULL, NULL/rgt, lft/NULL | ✅ PASS | Всичките 10 невалидни задачи: `invalid_hierarchy`, `applied_weight` 0, без изключение. `lft`/`rgt` остават NULL след всички изчисления, инсталации и rollback |
| 2 | Смесени валидни/родители/cross-project/невалидни | ✅ PASS | ppd-mixed: raw 36,3636…, display 36, total weight 22,0, включените редове — **идентични** с 1.3.20. Броячи: invalid 7, valid parent 2, legacy 9 (= 7 + 2). ppd-other 47,5/48 и контрол 87,5/88 също без промяна |
| 3 | Само невалидни задачи | ⚠️ **PASS в API / FAIL в UI** | Public API: `progress_available=false`, `raw=nil`, `unavailable_reason=no_eligible_issues`. **Overview, sidebar и детайлите показват „0%“** с лента, без предупреждение; REST JSON дава `percent_done: 0`, `raw_percent_done: 0.0`. Същото е и в 1.3.20 → наследено (PPD-21-02) |
| 4 | Невалидна + изключен статус/тракер/без оценка | ✅ PASS | I4/I5/I6 → само `invalid_hierarchy`; non-progress броячът е 3 (N1, N2, F1), без двойно броене |
| 5 | Детайли EN/BG, филтър, CSV | ✅ PASS | И в двата езика: двата нови реда в обобщението (7/2), бутон „Invalid hierarchy“ / „Невалидна йерархия“ с 7, причината е преведена. CSV с `filter_quick=invalid_hierarchy` → 7 реда, същите като в нефилтрирания CSV; името на файла съдържа `invalid-hierarchy`; формулата в темата е неутрализирана (`'=HYPERLINK…`) |
| 6 | Ограничен потребител | ✅ PASS | `ppddev`: private темите липсват в страницата и в двата CSV; бутонът брои 6 видими реда; агрегатът остава 7 и 36% (обхват на целия проект, както е договорено) |
| 7 | API summary/evidence | ✅ PASS | Базовите полета на summary и evidence съвпадат (0 разлики); `metrics` съдържа трите брояча; `is_parent`/`children_count` са реални (родителите 1/1, невалидните листа 0/0); невалиден родител с дете → `is_parent=true`, `children_count=1`, детето е включено |
| 8 | PB / PPH | ✅ PB PASS / ⛔ PPH BLOCKED | PB 0.1.8: `PB_PROVIDER_OK` за 3 проекта; панелът показва „Project progress 36.4%“ = raw на PPD. PPH: plugin-ът липсва; адаптерът е проверен само по код |
| 9 | Без миграции, collection, repair | ✅ PASS | `schema_migrations` остава 1 и 2; history таблиците остават с 0 реда; входните данни не се променят |

## Тестове на автора — реален Redmine 6.1.2 / MariaDB

`RAILS_ENV=test bundle exec rails test plugins/redmine_project_percent_done/test` (seed 15752):

**172 runs, 1151 assertions, 1 failure, 12 errors, 0 skips** (авторът на SQLite: 172/1208/0/0/0).

| Група | Брой | Причина | Извод |
| --- | --- | --- | --- |
| Тестове на history колектора | 10 errors | `ActiveModel::RangeError` в `finish_run` (`duration_ms` не се побира в int на MariaDB): тестът инжектира минало `now`, а `completed_at` е реалният часовник | **Артефакт на теста.** Същите 11 теста с `travel_to(now)` в QA копие → 11 runs, 53 assertions, 0 failures. Production пътищата (cron/admin) не подават `now` (PPD-21-03) |
| PPH тестове | 2 errors + 1 failure | PPH не е зареден; двата нови теста в `invalid_hierarchy_test.rb` нямат `skip`, а `skip`-ът в `history_coexistence_test.rb:18` се проваля в своя `ensure` | Тестова хигиена (PPD-21-04) |
| Останалите | 159 | | ✅ минават |

Тестовата база е подготвена с QA-only заобикаляне на PPD-21-01. Оригиналният файл на миграцията е върнат и сверен по SHA.

## Staging install / rollback (изолирана имитация)

| Стъпка | Резултат |
| --- | --- |
| Точният блок от `README_STAGING.txt` (1.3.20 → 1.3.21) | ✅ exit 0: `BEFORE_OK`, DB/код/assets backup (файлове 0600), `QA_BUILD_OK version=1.3.21 build=qa1`, `ASSETS_OK`, проверка на броячите, `AFTER_OK … settings_preserved=true`, PB OK ×3, `SUCCESS` |
| `ppd-staging-rollback-1.3.21-qa1.sh` | ✅ `ROLLBACK_VERSION_OK=1.3.20`, `SUCCESS`. Кодът е **байт по байт** равен на 1.3.20; БД (checksum на issues, миграции, история) — без промяна |
| Повторна инсталация след rollback | ✅ `SUCCESS`; маркерът сочи backup на 1.3.20 |
| Повторно пускане върху вече инсталирана 1.3.21 | ⚠️ `SUCCESS`, но маркерът за rollback вече сочи backup на **1.3.21** (PPD-21-05) |

## Производителност (Public API, 5000 задачи, 500 с NULL, медиана от 5)

| | Summary | Evidence |
| --- | --- | --- |
| 1.3.20 | 232 ms | 560 ms |
| 1.3.21 | 220 ms | 483 ms |

Резултат: без регресия. Raw 49,9558 и в двете версии; броячи legacy 500 = invalid 500 + valid parent 0.

## Браузър

46 проверки, **41 PASS / 5 FAIL**. Нито един FAIL не идва от промяната PPD-N-01:

- 3 FAIL-а са PPD-21-02: 0% при недостъпен прогрес в Overview, детайлите и REST.
- 2 FAIL-а бяха мое грешно очакване: REST JSON никога не е съдържал броячите на родителите и не е част от промяната (виж наблюденията).

Без JS грешки.

---

## Находки

### PPD-21-01 — P2 — потвърдена, наследена — fresh миграция 001 пада върху MariaDB/MySQL

- **Файл:** `db/migrate/001_create_project_percent_done_history.rb:32`, `:33`, `:115`.
- **Стъпки:** чиста Redmine 6.1.2 база върху MariaDB 10.11 → `rake redmine:plugins:migrate` (със 1.3.20-r2 и с 1.3.21).
- **Очаквано:** миграции 1 и 2 минават.
- **Реално:** `Mysql2::Error: Can't create table project_percent_done_snapshots (errno: 150 "Foreign key constraint is incorrectly formed")`. Причината е, че `Migration[6.1]` създава `id bigint`, а `collection_run_id`, `officialized_by_run_id` и `project_percent_done_snapshot_id` са `t.integer`. MariaDB е DDL без транзакции, затова остават 2 таблици, а миграцията не е записана; повторното пускане пада с „table already exists“. SQLite не проверява типовете, затова тестовете на автора минават.
- **Impact:** нова инсталация, DR възстановяване, нов клиент и всяка MariaDB CI/тестова база. **Не засяга** вашия staging/production: там миграция 2 е записана и скриптът го проверява. Хипотеза: таблиците там са създадени по друг път; заслужава `SHOW CREATE TABLE`.
- **Поправка:** `t.bigint` за трите колони в 001 (за нови инсталации). За съществуващите — нова миграция 003, която уеднаквява типовете, ако се различават. Добавете MariaDB/MySQL в CI.
- **Тест:** fresh `redmine:plugins:migrate` на MariaDB + `SHOW CREATE TABLE` проверка.

### PPD-21-02 — P2 — потвърдена, наследена — при недостъпен прогрес UI и REST показват 0%

- **Файлове:** `app/views/project_percent_done/show.html.erb` (обобщение), hooks `_overview`/`_sidebar`, `ProjectPercentDoneController#api_payload` и `show.api.rsb`. Всички ползват `@result.percent_done`/`raw_percent_done` от празния резултат.
- **Стъпки:** проект само с невалидни задачи (или само с родители/изключени) → Overview, sidebar, „Project % done“, `/projects/:id/percent_done.json`.
- **Очаквано (критерий 3 на ръководството):** „не се показва валиден 0% напредък“, както в Public API.
- **Реално:** Overview и sidebar: „Project % done 0%“ с лента; детайлите: „Project % done: 0%“ без предупреждение; REST: `percent_done: 0`, `raw_percent_done: 0.0`. Public API правилно връща `progress_available=false`, `raw=nil`. 1.3.20 се държи по същия начин.
- **Impact:** потребителят вижда „0% напредък“, а реално данни няма. REST клиентите не могат да различат 0% от „няма данни“.
- **Поправка:** при `!progress_available` показвайте „—“ / „Няма изчислим напредък“ с причината, в UI и в REST (`null` + `unavailable_reason`). Ако REST трябва да остане непроменен заради съвместимост, коригирайте критерий 3 в ръководството.
- **Тест:** functional тест за Overview/детайли/REST при `no_eligible_issues`.

### PPD-21-03 — P3 — потвърдена — смесени часовници в `finish_run`

- **Файл:** `lib/project_percent_done/history/snapshot_collector.rb:336` — `duration_ms = (Time.zone.now - run.started_at) * 1000`, където `started_at` е инжектираното `now`.
- **Impact:** 10 теста падат на MariaDB, а при всяко бъдещо ползване на минало `now` (например backfill) `duration_ms` би бил грешен или би препълнил колоната. Production cron/admin не са засегнати.
- **Поправка:** измервайте продължителността с monotonic clock отделно от логическото `now`. В тестовете ползвайте `travel_to`.

### PPD-21-04 — P3 — потвърдена — PPH тестовете не се пропускат без PPH

- **Файлове:** `test/unit/project_percent_done/invalid_hierarchy_test.rb:80` и `:96` (без `skip`); `history_coexistence_test.rb:18-27` (`ensure` извиква `Setting.plugin_redmine_project_progress_history=` и след `skip`).
- **Поправка:** `skip … unless defined?(ProjectProgressHistory::…)` в началото и `ensure … if defined?(ProjectProgressHistory::Settings)`.

### PPD-21-05 — P3 — потвърдена — повторна инсталация на същата версия презаписва маркера за rollback

- **Файл:** `ppd-staging-install-1.3.21-qa1.sh:279-280`.
- **Стъпки:** инсталирайте 1.3.21, после пуснете README блока отново.
- **Реално:** `staging-last-backup.txt` сочи backup с `version=1.3.21`, и rollback скриптът „възстановява“ 1.3.21. Backup-ът на 1.3.20 остава на диска, но трябва да се избере ръчно.
- **Поправка:** при инсталирана версия, равна на целевата, спрете с ясно съобщение или не презаписвайте маркера. Позволете на rollback скрипта да приема изричен път до backup.

### PPD-21-06 — P3 (nit) — потвърдена — остатъци от автоматичното генериране на скриптовете

- `install …sh:59` и `:309`: временната директория е `/tmp/ppd-staging-1.3.21-r2.*`, а трябва да е qa1.
- `install …sh:107`: коментарът споменава „accepted r2 base plus locale-only overlay“.
- `show.html.erb:59-66`: двата нови реда са в началото на обобщителната таблица, пред „Issues included“, с различен отстъп. Функционално е правилно, но визуално е по-естествено до останалите изключвания.

### Наблюдения (не са дефекти)

- **REST JSON** (`percent_done.json`/`.xml`) няма нито новите, нито стария брояч за родители. Така е и в 1.3.20. Новите броячи са в Ruby Public API и evidence, както казва ръководството.
- **Тестът на PB 0.1.8** `test/integration/real_ppd_test.rb:36` очаква PPD `1.3.19` и ще падне с 1.3.21. Това е в пакета на PB, не на PPD.
- Броячите в обобщението и в API са за целия проект, а бутоните-филтри броят само видимите редове. Това е според договореното, а предупреждението в страницата го обяснява.

## Обхват и ограничения

- **Не е проверено:**
  - реалният staging хост: cPanel venv, Passenger, темата на GCR, реален `log/staging.log`;
  - PPH 0.7.2 адаптерът и неговите тестове;
  - r3-text локализационният overlay — базата е 1.3.20-r2;
  - SMTP и cron.
- **Assets:** в имитацията директорията `public/plugin_assets/…` липсваше преди първата инсталация, затова asset backup-ът беше празен. На реалния staging той ще съдържа текущите файлове. CSS е непроменен от 1.3.20.
- **QA-only заобикаляне:** за подготовка на изходната и тестовата схема е използвано временно `bigint` в копие на миграцията. Оригиналният файл е върнат и сверен по SHA. Кодът на 1.3.21 не е променян.

## Приоритетен план

1. **Staging:** приемете 1.3.21 qa1. Върху реалния staging пуснете README блока, проверете PPH адаптера и snapshot с пълно evidence.
2. **Преди production:** решение за PPD-21-02; commit и tag (например `qa-v1.3.21-qa1`); `SHOW CREATE TABLE` на трите history таблици.
3. **Следваща версия (без блокиране):**
   - PPD-21-01: поправка на миграцията и MariaDB в CI;
   - PPD-21-03 и PPD-21-04: тестова хигиена;
   - PPD-21-05: защита на маркера за rollback;
   - PPD-21-06: дребни козметики.
