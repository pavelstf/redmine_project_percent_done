# Staging acceptance — PPD 1.3.21 qa8

Approved on 2026-11-30. Staging installation and recovery were performed using op4 on 2026-11-29.

- Runtime archive `redmine_project_percent_done-1.3.21-staging-20261128-qa8.zip`, SHA-256 `a335cea787ab35315f56b2bfa9435bdaa03ef289405c8ea950784470e96c9790`. Production promotes those exact bytes.
- The three PPD history tables converted to InnoDB with verified logical fingerprints. Preparation backup `ppd-innodb-before-20261129T152448Z-3572651.sql`, SHA-256 `87079de76b140a958f335370d96e2e7f614036bed0c91469a03b5f7b947071da`.
- Locked installer DB backup `redmine_project_percent_done-staging-db-backup-20261129T152615Z-3580339.sql.gz`. Migrations 003 and 004 completed. PPD data, settings and the checked PPH counts were preserved. Both web endpoints returned the login form and the original crontab was restored byte-for-byte.
- UI confirmed PPD 1.3.21, PPH 0.7.2 and Project Budget 0.1.8. The user accepted progress, unavailable-progress, and exclusion checks. Historical PPH snapshot #4147 opened with Complete evidence and 575 captured tasks.

PPH run **#126** started at **2026-11-30 00:20:11 +02:00**, finished successfully at 00:20:20, and created **55** daily rows. Provider `project_percent_done`, business timezone **Europe/Sofia**.

| Project | Snapshot | Period | Source | Evidence |
|---|---|---|---|---|
| 195 | 4532, daily operational | 2026-11-30 | PPD 1.3.21, algorithm 1.2 | Complete |
| 195 | 4587, official weekly | 2026-11-23 to 2026-11-29 | Daily #4532, target 2026-11-30, offset 0, PPD 1.3.21/algorithm 1.2 | Complete |

Both use the capture at 2026-11-29 22:20:17 UTC / 2026-11-30 00:20:17 Sofia. Acceptance marker `PPH_STAGING_CRON_OK run_id=126 project_id=195 daily_id=4532 weekly_id=4587`. Evidence integrity was checked for these two snapshots.
