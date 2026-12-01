# Production acceptance — PPD 1.3.21

GCR production deployed the staging-approved qa8 runtime on 2026-11-30 using
`ppd-production-1.3.21-20261130-r6.zip`.

- Locked InnoDB preparation converted all three PPD history tables and verified
  their content. The installer created a separate locked DB backup and applied
  migrations 003 and 004.
- Verification confirmed PPD history content and PPH counts/MAX(id) against
  baseline, plus the PPH 0.7.2 and Project Budget 0.1.8 integrations.
- Production login probes passed after web restoration and the restored
  crontab matched the original byte for byte.
- UI checks covered plugin versions, available and unavailable progress in PPD
  and Project Budget, distinct parent/invalid-hierarchy counters, and reading
  existing PPH snapshot #5344 with Complete evidence and 578 captured tasks.

## Automatic PPH capture on 2026-12-01

Production cron run **#134** succeeded from **00:20:11 to 00:20:21**
Europe/Sofia (+02:00). It created 55 daily records for provider
`project_percent_done`. Its target daily period was **2026-12-01**.

Both checked snapshots for **project #9** used **PPD 1.3.21**, **algorithm 1.2**,
and had **Complete evidence**. Both record the same source capture,
**2026-12-01 00:20:12 +02:00** (**2026-11-30 22:20:12 UTC**).

| Snapshot | Kind | Period | Provenance |
|---|---|---|---|
| #5355 | Daily operational | 2026-12-01 | Recorded by cron run #134 |
| #5410 | Official monthly | 2026-11-01 to 2026-11-30 | Promoted from #5355 within run #134, target 2026-12-01, offset 0 days |

The read-only verification returned `PPH_PRODUCTION_DAILY_OK` and
`PPH_PRODUCTION_MONTHLY_OK`. Evidence integrity was verified for these two
records. The count of 55 describes all new daily records in the run.
