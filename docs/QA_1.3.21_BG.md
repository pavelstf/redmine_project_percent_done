# PPD 1.3.21 qa8 — R7-01–R7-03 и повторен QA

Историческо QA ръководство за build qa8. [Production проверката](PRODUCTION_ACCEPTANCE_1.3.21.md) е завършена. Алгоритъм 1.2, public contract 1.0, evidence schema 1.0.

## Ново в qa8

- R7-01: backup се пише в .sql.partial, публикува се като .sql само при успех;
  неуспехът оставя .sql.failed без SHA/JSON за успешен backup. Проверете отказ
  без LOCK TABLES, exit !=0, spawn failure и прекъсване без валиден .sql файл.
- R7-02: inspect отчита engines на projects/history, cascade, orphan count и
  snapshot sample IDs. 004 добавя project cascade към legacy; fresh FK не се
  дублира. Всички project проверки са преди първото history DDL и замяна на код,
  включително при pending 003. Сираци/неподдържан core engine отказват без cleanup.
- Подготвена legacy база -> 004 -> Project#destroy трябва да остави 0 snapshots
  и issue snapshots за изтрития проект. Други проекти/история са непроменени.
- Core projects MyISAM НЕ се конвертира автоматично. Не добавяме app hook като
  скрит fallback; нужно е отделно решение за средата. Никакво изтриване на сираци.
- R7-03: backup preflight има отделна phase; apply при подготвени history таблици
  не прави нов dump/locks. Проверете със зададен несъществуващ dump executable.
- Schema version 4; повторни миграции и rollback към код 1.3.20 запазват 004.
  Live progress/API/evidence са непроменени. Реалните PPH проверки са записани в staging и production отчетите.

## Запазени промени от qa7

- Реалният GCR qa6 спря на MyISAM. Code/assets rollback до 1.3.20 е успешен;
  collection_run_id остава частично разширена. Това е нов изричен regression fixture.
- Engine preflight в installer и 003 отказва преди DDL/backup/замяна на код,
  включително при смесени/неизвестни engines. Няма автоматична конверсия.
- Fresh 001 създава InnoDB и проверява съществуващите таблици/FK targets.
- Backup preflight обхваща цялата база. Default transactional режим отказва
  при non-InnoDB; locked режим изисква PPD_WRITERS_STOPPED=YES и отделен
  maintenance прозорец. Вижте INNODB_PREPARATION_BG.md за точните ограничения.
- Изпитайте точната test/fixtures/legacy_myisam_schema.sql със синтетични данни,
  original и qa6 partial състояния: отказ без промяна на схема/редове/маркери.
- Изпитайте отделния inspect/apply инструмент, прекъсване/повторение, отказ при
  backup/права, запазени fingerprints/колони/индекси/collation/auto_increment;
  след подготовка 003 добавя FK без промяна на съдържанието.
- Native migration отчетът вече е НОВ за qa7; точните Ruby/AR/DB версии са в него.
  Пълните Redmine seed runs са на SQLite; native MariaDB проверката е отделна.
- PPH/PB, проценти/API/evidence и production gate-овете остават непроменени.

## Запазени промени от qa6

- R5-01: rollback без аргумент при липсващ маркер спира с ясно съобщение
  Rollback marker not found и указание pass an absolute backup path.
  Отказът е преди restore, без промяна на код/assets или създаване на маркер.
- В изолирана QA среда проверете липсващ маркер и отказа. След това подайте
  абсолютен път до действителен backup и проверете нормалното възстановяване.
- Runtime кодът и миграциите са идентични с qa4/qa5. R4-01/R4-02 са затворени
  от независимия QA на qa5 върху MariaDB. Трите фиксирани seed-а се повтарят.
- Предишните staging/production gate-ове остават в сила.

## Запазени промени от qa5

- R4-01: двата тестови класа възстановяват входния I18n.locale. Notifier
  очаква изрично английския език на писмото и изпраща при текущ locale bg.
  Целият набор се изпълнява с фиксирани seed-ове 222, 28806 и 18926.
  CI матрицата MariaDB/MySQL съдържа същите seed-ове; локалният отчет е SQLite.
- R4-02: preflight отпечатва един STEP. Липсващ rollback backup има ясно
  съобщение Backup file not found преди realpath. Относителни аргументи се
  отказват изрично: подайте абсолютен път от отпечатания backup резултат.
- Повторете трите seed-а и rollback с липсващ/относителен път: отказът трябва
  да е преди restore, без промяна на код/assets/маркер. Проверете един STEP.
- Runtime файловете са идентични с qa4; няма промяна на schema/API/evidence.
  MariaDB migration отчетът в пакета е изрично означен като повторно използван
  от qa4, а не ново изпълнение на пълния Redmine набор върху MariaDB.

## Запазени промени от qa4

- R3-01: след успешна проверка на възстановената версия rollback обновява
  атомарно маркера към реално използвания backup и отпечатва път/версия.
  След изричен rollback към 1.3.20, следващият rollback без аргумент трябва
  пак да възстанови 1.3.20, а не по-новия build от стария маркер. При отказ
  на проверката маркерът не се променя. Сравнение само по версия не се ползва.
- R3-02: отделна фаза history reference preflight преди backup/замяна;
  до 3 примерни history row ID за всяка категория с проблем. Отрицателни
  unsigned стойности и overflow не се броят повторно като сираци.
  Примерите са ID на редове от посочената history таблица, не issue_id.
- Rollback има собствен минимален verifier, без before/preflight блокове.
  Проверява версия, schema 2/3 и history таблици/index; запазва DB/историята.
  Скриптовете четат правилния log/production.log и на staging.
- Повторете многостъпковия сценарий 1.3.20 → qa2/qa3 → qa4 → изричен
  rollback към 1.3.20 → rollback без аргумент; кодът трябва да остане 1.3.20.
  Повторете и отрицателните/overflow/сирак сценарии с еднакви schema/data
  checksums при отказ и при повторение. Тествайте само изолирана QA база.

## Запазени промени от qa3

- R2-01: миграция 003 първо проверява ВСИЧКИ референции, преди първото DDL.
  При сираци, отрицателни unsigned стойности, стесняване или overflow спира
  с таблица/колона/target, брой проблемни редове и насоки за одобрен recovery
  план. Не изтрива/поправя история. Всички проблеми се събират в един отчет.
- Инсталационният скрипт изпълнява същата read-only проверка от извлечения
  кандидат код в отделна preflight фаза, преди DB backup/замяна на кода. Изисквайте
  HISTORY_PREFLIGHT_OK при нормално обновяване. Това работи и ако 003 вече е
  записана от qa2 и няма да се изпълни повторно от мигратора.
- R2-04: при повторен идентичен build с променен файл фазата е
  installed build integrity verification и остава ясно съобщението с файла.
- Повторете S5/S8/S9 (и overflow), особено с проблем само в последната
  референция: SHOW CREATE TABLE и checksum на редовете трябва да са същите
  преди/след отказа и при повторно изпълнение. Тествайте само изолирана QA база.
- Това не променя live проценти, schema version 3, API/evidence или история.
  Поддържаните qa2 сценарии и production gate-ове по-долу остават в сила.

## Промяна

При NULL в lft и/или rgt задачата остава изключена с нулево тегло, но вече с
причина invalid_hierarchy. Не се поправят данни. Правилото за родители и
процентите остават същите, включително при деца в други проекти.

Новите броячи са excluded_invalid_hierarchy_issue_count и
excluded_valid_parent_issue_count. Старият excluded_parent_issue_count запазва
legacy сумата от двата. Не събирайте трите брояча заедно.
Valid означава налични граници, не пълна валидация на nested set.

## Матрица за QA

1. NULL/NULL, NULL/rgt и lft/NULL: причина invalid_hierarchy, нулево тегло,
   без exception и без промяна на входните данни.
2. Смесени валидни leaf, родители в същия/друг проект и невалидни задачи:
   raw/display/total weight същите като 1.3.20; разделени броячи.
3. Само невалидни задачи: progress_available=false, raw=nil,
   unavailable_reason=no_eligible_issues; не се показва валиден 0% напредък.
4. Invalid + изключен статус/tracker/липсваща оценка: invalid_hierarchy има
   приоритет и не се брои повторно сред останалите изключвания.
5. Calculation details EN/BG: отделни обобщени броячи и филтър; CSV със/без
   филтър показва същите видими задачи и преведена причина.
6. Ограничен потребител не вижда private задачи в редове/CSV; филтрите броят
   видимите редове, агрегатът запазва общия проектен обхват.
7. API summary/evidence дават еднакви базови полета; новите броячи присъстват
   в evidence metrics, is_parent/children_count отразяват реалните деца.
8. PB остава съвместим и показва същия raw процент. PPH адаптерът запазва
   новите метрики/причина; ново evidence се оценява complete.
9. Миграция 003 уеднаквява типовете на history references с техните PK при
   MySQL/MariaDB и проверява constraints. Няма collection, repair/backfill
   или промяна на стойностите в стари snapshots.

## Повторни проверки PPD-21-01–06

- 01: fresh миграции 001–003; повторно изпълнение; частична 001; upgrade с
  32-bit refs към 64-bit PK при запазени редове и constraints. Съгласувани
  32-bit PK/refs не се разширяват без нужда. Няма автоматично стесняване или
  изтриване на история. Down е необратим; rollback връща само код/assets.
- 02: empty, invalid-only, non-progress-only и ignored-only проекти: UI показва
  недостъпен напредък с причина, без лента. JSON percent_done/raw_percent_done
  са null, progress_available=false, unavailable_reason=no_eligible_issues или
  no_usable_weight. XML използва nil=true. Истинският 0% с положително тегло
  остава число 0 с progress_available=true. REST клиенти трябва да обработват null.
- 03: историческо now не променя duration_ms (monotonic clock); тестовете
  използват замразен календар. Production часовникът не се променя.
- 04: пълен набор със/без PPH; optional интеграцията се пропуска изрично.
  Основният invalid-parent тест остава активен и без PPH.
  Изолираният SQLite DDL тест се пропуска на MySQL/MariaDB; там проверявайте
  реалните fresh/upgrade миграции, а не SQLite варианта на теста.
- 05: един и същ build два пъти: вторият проверява hashes и приключва без
  нов backup/миграция/замяна/промяна на rollback маркера. Различен build със
  същата версия е update. Rollback приема и абсолютен път до code backup.
- 06: папките/маркери са qa2; двата брояча са до останалите изключвания;
  няма коментар за r2 locale overlay.

В пакета има реалните локални MariaDB DDL резултати с точните версии. Това
не е пълен Redmine/MariaDB run. Добавен е CI за Redmine 6.1.2 и MariaDB 10.11 /
MySQL 8.0; изпълнението му и независимият повторен MariaDB QA остават отделни
проверки. Staging и production проверките с PPH 0.7.2 са завършени.

Трите NULL комбинации се създават автоматично в изолираната тестова база.
Не повреждайте йерархията на реални production/staging задачи за QA.
Ръчно възпроизвеждане с повредени данни се прави само в отделна QA база.

## Инсталация

Използвайте външния QA bundle. Той съдържа runtime ZIP, source ZIP, резултати,
SHA256SUMS и самостоятелни staging install/rollback скриптове. Качете целия
bundle в plugins директорията на целевата staging среда и следвайте README_STAGING.txt.
Скриптът прави backup на база/код/assets и проверява manifest, версия и API.
Той не създава повредени тестови задачи и не стартира history collection.
