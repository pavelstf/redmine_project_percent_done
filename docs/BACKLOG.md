# Project Percent Done backlog

Current as of 2026-12-01 after production acceptance of 1.3.21.

## PPD-N-01 — distinguish invalid hierarchy from excluded parents

Closed in 1.3.21. PPD reports `invalid_hierarchy` separately from excluded
parents in UI diagnostics, API and issue evidence. The checks cover missing
tree boundaries and valid same-project and cross-project parents. See the
[QA matrix](QA_1.3.21_BG.md) and [production acceptance](PRODUCTION_ACCEPTANCE_1.3.21.md).

The qa2–qa8 remediation sequence is recorded in the changelog and test log.
Additional orphan repair and consolidated inspection diagnostics remain optional
follow-up from the qa8 report. Affected deployment data passed orphan preflight.

## PPD-OPS-01 — verify the next scheduled PPH capture

- Status: CLOSED, 2026-11-26; production read-only verification passed.
- Natural cron run 129 started 2026-11-26 00:20:11 Europe/Sofia
  (= 2026-11-25 22:20:11 UTC), successful, zero errors, created 55 daily snapshots.
- Snapshots 5025..5079 all passed: source PPD 1.3.20, algorithm 1.2,
  complete verified shared evidence, period 2026-11-26..2026-11-26,
  recorded Europe/Sofia and captures within the run. Summary: 55/55 passed.
- This verifies fresh native capture, not an existing-only/manual execution.
  No collection, repair, backfill or history writes were performed by the check.
- Evidence: docs/PPH_CRON_ACCEPTANCE_20261126.md. Scope is production daily
  capture; it does not certify a later weekly/monthly promotion or staging cron.

## PPD-CSV-01 — optional extension of formula-prefix neutralization

- Status: optional, low priority; carried forward from docs/HANDOFF_1.3.17.md.
- Decide whether additional leading characters (e.g. tab/CR) need neutralizing
  if spreadsheet safety requirements expand. Review current prefix handling
  first; do not infer a confirmed vulnerability from this optional item.

## PPD-PERF-01 — representative large-project performance measurements

- Status: deferred measurement, low priority; tracked from docs/QA_1.3.20.md.
- Measure overview/details/API/evidence on representative deployed data and
  record issue count and timing. Consider persistent caching/background
  recalculation only if measurements justify it (README future enhancement).

These are future work or outstanding observations, not open release blockers.
