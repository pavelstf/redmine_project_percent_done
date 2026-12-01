# Отделна подготовка MyISAM → InnoDB — qa8

Процедурата е отделна от инсталатора. Режимът по подразбиране е inspect. Подготовката променя engine само на трите PPD history таблици и проверява съдържанието им.
Кодът 1.3.20 може да остане инсталиран по време на подготовката.

## Ново в qa8

Inspect отпечатва PROJECT_REFERENCE: engines на projects/history, orphan_count,
до 3 snapshot row IDs и cascade=true/false. При сираци проверката отказва без
изтриване. При MyISAM projects apply/upgrade отказва: core таблицата НЕ се
конвертира от този инструмент. Нужно е отделно решение, не автоматичен cleanup.
Миграция 004 добавя липсващия project cascade само при съвместима InnoDB схема
и валидни данни. Fresh FK се разпознава без дублиране. Code rollback запазва 004.

Неуспешен dump остава .sql.failed; при внезапно прекратяване може да остане
.sql.partial. Само успешен, непразен dump се публикува като .sql и получава SHA.
Тези failed/partial файлове НЕ са recovery backups. Не ги използвайте за restore.

Apply при вече InnoDB history и валиден project preflight приключва с no-op,
без dump, locks или нови backup артефакти. Това не заменя миграция 004.

## Преди apply

1. Разархивирайте целия qa8 bundle в staging/plugins и проверете SHA256SUMS.
2. Изпълнете inspect и запазете изхода. Проверяват се engines и данните,
   включително частичният BIGINT от неуспешния qa6. Няма стесняване.
3. Уговорете maintenance прозорец. Спрете ВСИЧКИ writers към staging DB:
   web заявки, cron/PPH/други jobs, workers и външни интеграции. Само съобщение
   „maintenance“ в UI не доказва липса на записи. Скриптът не ги спира вместо вас.
4. Потвърдете свободно дисково пространство за копие на най-голямата таблица,
   индекси и SQL backup; права ALTER/SELECT/LOCK TABLES и наличен InnoDB.
   При липсващи права backup/ALTER отказва; няма автоматичен fallback.
5. Имайте отделен проверен recovery backup и изпитан restore върху копие.
   Старият qa6 single-transaction dump не е достатъчно доказателство за
   консистентност на MyISAM при конкурентни записи.

## Подготовка с operator комплекта за средата

Използвайте проверения operator комплект за конкретната среда. Изпълнете
read-only inspect, влезте в maintenance и потвърдете спирането на всички writers
преди apply. Проверете отчета за конверсията и хеша на backup файла.

Само когато има нужда от конверсия, apply първо прави пълен DB dump с --skip-single-transaction --lock-tables,
без глобален lock за други hosting бази; password не е в argv. Всички writers
трябва да останат спрени и след освобождаването на dump locks до края на upgrade.
Backup е plugins/ppd-innodb-before-<UTC>-<PID>.sql, права 0600, SHA256 и JSON отчет.
След това преобразува САМО трите project_percent_done_* history таблици,
проверява logical SHA256/брой редове, колони, null/default и индекси.
При проблем спира и оставя backup + отчет за завършените таблици.
Не създава FK и не изпълнява 003/004; това прави последващият installer.

Успех: SUCCESS: PPD legacy tables prepared as InnoDB; content verified; migrations 003/004 not run.

## Последващ upgrade

При цялата DB на InnoDB използвайте стандартния qa8 install блок.
Ако в DB остават други MyISAM таблици, не ги преобразувайте автоматично:
запазете maintenance и използвайте изричния locked backup режим:

В контролирания operator комплект `install` задава locked backup режим след
проверка на maintenance и DB сесиите.

Не възобновявайте writers преди финален SUCCESS и проверките на схемата.

## Recovery

DDL не е обща транзакция. При прекъсване: запазете maintenance, backup, JSON
и изхода; inspect показва текущото състояние. Повторен apply прави нов backup само ако има оставащи MyISAM history таблици,
пропуска вече InnoDB таблиците и проверява данните отново. Не пускайте migration
DOWN и не стеснявайте BIGINT. Code rollback връща код/assets, а конверсията и
схемата остават. DB restore е отделна изрично одобрена операция, само при спрени
writers и след преглед на това кои записи ще бъдат върнати. Не ресторвайте
цялата DB само защото upgrade е спрял. Не сменяйте core engines в тази процедура.

## QA

Проверете dry inspect без промени; MyISAM refusal на installer/003; missing
backup privileges; смесени и неизвестни engines; interruption/resume;
повторен apply; запазени fingerprints и schema properties; успешна 003 след
подготовката; unrelated MyISAM transactional refusal и locked dump/restore.
Тестовият fixture е точната DDL схема от staging 2026-11-28, със синтетични данни.
