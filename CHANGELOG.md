# Changelog

All notable changes to this project are documented in this file.

The format follows the spirit of Keep a Changelog, and this project uses semantic versioning.

## [1.3.21] - 2026-11-30

GCR production deployment used the staging-approved qa8 runtime. See the
[production acceptance with PPH verification](docs/PRODUCTION_ACCEPTANCE_1.3.21.md).

qa8 (2026-11-28): R7-01 publishes successful dumps atomically from .partial;
failed dumps are .failed. R7-02 adds project reference inspect/preflight and
migration 004 for missing ON DELETE CASCADE; orphans/incompatible core engines
refuse without cleanup. R7-03 separates backup phase and skips unnecessary
prepared apply backups. Code rollback retains migrations 3/4.

qa7 (2026-11-28): reject unsupported history engines before DDL/deployment;
force InnoDB on fresh MySQL history tables and validate existing FK targets.
Full-database backup rejects non-InnoDB in transactional mode; explicit locked
mode requires all writers stopped. Separate inspect/apply legacy preparation
backs up first and verifies data/schema while allowing interrupted conversion
recovery. Exact staging MyISAM DDL and partially widened qa6 state are tested.

qa6 (2026-11-27): R5-01 adds a descriptive missing rollback-marker error
with absolute backup-path guidance, before restoration. Regression verifies
unchanged code/assets, no marker creation and no restart. Runtime code unchanged.

qa5 (2026-11-27): R4-01 restores test locales and pins mail assertions to
the mail language, including a Bulgarian caller locale regression. CI uses
fixed seeds 222, 28806 and 18926. R4-02 prints one preflight STEP and clearly
rejects missing/relative rollback paths. Runtime code is identical to qa4.

qa4 (2026-11-27): update rollback target marker atomically after verified restore;
dedicated preflight phase, bounded history row-ID examples and disjoint error
categories; compact rollback verifier without unused preflight code.

qa3 (2026-11-27): read-only preflight across all history references before the
first DDL and before installed code replacement; contextual orphan/type/range
diagnostics with recovery guidance. Correct installed-build integrity phase.
History row values, live percentages and schema version 3 are unchanged.

qa2 remediation: repeatable MySQL/MariaDB migration 001 with bigint history
references, conditional migration 003 preserving rows/constraints; unavailable
live UI/REST (null + availability/reason), monotonic collector duration and
frozen-clock tests, optional-PPH test guards, exact-build deployment no-op,
explicit backup selection on rollback, cleaned QA names/counter layout.
Added MariaDB/MySQL Redmine CI. REST consumers must accept null progress.

- PPD-N-01: separate invalid_hierarchy exclusion reason for missing lft/rgt.
- Add distinct invalid/parent counters without changing legacy V1 counter meaning.
- Add EN/BG and fallback labels, details counters/filter and CSV reason.
- Preserve algorithm 1.2, API/evidence 1.0 and stored history.

## [1.3.20] - 2026-11-24

r3-text (2026-11-25), approved on staging and production: corrected the parent
exclusion explanation in all 50 locale files; parents are excluded regardless
of the children's project. Calculation/version/algorithm unchanged. Added
self-contained, verified deployment/rollback scripts and production evidence.
Full tests: 165 runs/1084 assertions, zero failures/errors/skips.

QA build r2 (2026-11-25): safely exclude incomplete NULL nested-set coordinates,
add real Redmine/API/Overview regressions, normalize text to LF, restore the
1.3.19 changelog entry and verify LF-only package payloads. Plugin/algorithm
versions remain 1.3.20/1.2; prior QA archives are preserved.

- Fixed floor/ceil decimal-estimate errors using exact weighted arithmetic.
- Algorithm 1.2 excludes every parent, including cross-project parents; evidence
  child metadata follows the same global hierarchy. Existing snapshots stay as-is.
- Replaced quadratic ID membership checks with sets while keeping public arrays.
- Fixed Norwegian YAML locale root and strengthened locale validation.
- Replaced external SMTP error text in flash with a safe localized message.
- Made migration 002 down explicitly irreversible before any DDL or data changes.
- Clarified partial English locale fallbacks and details-page availability.
- Separated installation archives from QA/source materials. See docs/QA_1.3.20.md.

## [1.3.19] - 2026-10-11

- Added opt-in `include_evidence: true` to Public API V1 for trusted consumers
  such as Project Progress History, including grouped metrics, provider metadata
  and scalar issue evidence with notes. Default aggregate result shape remains
  backward-compatible; evidence schema 1.0, public contract 1.0 and algorithm 1.1.
- Added API documentation and regression coverage. Full Redmine 6.1.2 suite:
  153 runs, 867 assertions, 0 failures, 0 errors, 0 skips.
- Staging and production validation were approved on 2026-10-11; production
  bytes were promoted from the approved staging ZIP. See docs/HANDOFF_1.3.19.md
  for the package hashes and deployment evidence.

## [1.3.18] - 2026-10-01

### Added

- Added a defensive coexistence guard for `redmine_project_progress_history`
  ownership of historical progress behavior.
- Added a Project Percent Done cleanup inventory documenting which legacy
  history surfaces stay, which are guarded, and which are deferred for a future
  cleanup cycle.

### Changed

- When Project Progress History is active, Project Percent Done suppresses its
  old history settings, admin actions, cron tasks, and snapshot writer while
  keeping the live Project % Done page and Public API V1 available.
- Legacy dashboard/sidebar snapshot freshness rows are also suppressed while
  Project Progress History owns history, so Project Percent Done presents only
  the current Project % Done/provider surface in the UI.

### Fixed

- Fixed Project Percent Done stylesheet loading on GCR staging by using the
  stable Redmine plugin asset path instead of a fingerprinted asset-pipeline URL
  that is not produced by the guarded asset refresh.

## [1.3.17] - 2026-09-29

### Changed

- Clarified calculation details visibility: the project percentage remains a
  single all-project aggregate, while detail rows and CSV exports are limited to
  issues visible to the current user.

## [1.3.16] - 2026-09-24

### Security

- Extended diagnostic CSV formula neutralization to also escape string values
  that begin with tab or carriage-return characters.

## [1.3.15] - 2026-09-24

### Security

- Escaped formula-like string values in diagnostic CSV exports by prefixing
  fields that begin with `=`, `+`, `-`, or `@`.

### Changed

- Diagnostic CSV exports now follow the active table filters and include
  sanitized filter suffixes in downloaded filenames.

## [1.3.14] - 2026-09-24

### Changed

- Restyled calculation detail quick filters as Project Risk-style pill badges
  with per-filter count bubbles and clearer active-state highlighting.
- Ensured historical issue detail `Subject` columns use the same left-aligned
  treatment as the live included/not-included issue tables.

## [1.3.13] - 2026-09-23

### Fixed

- Diagnostic details now list not-included issue rows when all eligible leaf
  issues are excluded by non-progress status or tracker rules.
- The excluded non-progress applied weight diagnostic now uses the same
  fallback weighting as normal diagnostics when all candidate issues are
  excluded.

## [1.3.12] - 2026-09-16

### Added

- Added a `No tracker exclusions` setting mode so tracker-based project
  progress exclusions can be explicitly disabled.
- Exposed `non_progress_tracker_scope` in live and historical calculation
  metadata.

## [1.3.11] - 2026-09-16

### Added

- Added CSV exports for the included and not-included diagnostic issue tables.

### Changed

- Updated diagnostic issue list sections to use the same compact collapsible
  header pattern as Project Contribution.
- Added comfortable cell padding to diagnostic issue tables.

## [1.3.10] - 2026-09-16

### Fixed

- Loaded the plugin stylesheet on the calculation details page so diagnostic
  issue table styling is applied there.
- Left-aligned the Subject column in the diagnostic issue tables.
- Replaced the diagnostic table filter label with a plugin-owned locale key.

### Added

- Wrapped the included and not-included diagnostic issue lists in collapsible
  Redmine-style sections.

## [1.3.9] - 2026-09-16

### Added

- Added local filters for the included and not-included diagnostic issue
  tables: text search, status dropdown, notes/reason dropdown, quick filters,
  and visible/total counters.

## [1.3.8] - 2026-09-16

### Fixed

- The non-progress status selector now refreshes its status choices immediately
  when administrators switch between no exclusions, closed statuses, and all
  statuses.

### Changed

- Added an explicit "No status exclusions" mode and made it the default status
  exclusion scope.

## [1.3.7] - 2026-09-16

### Added

- Added non-progress status and tracker settings for excluding direct leaf
  issues from live project progress numerator and denominator calculations.
- Added status scope control so administrators can keep the safer closed-status
  default or intentionally allow all statuses for non-progress exclusions.
- Stored configured non-progress IDs and audit metadata in new history snapshot
  settings and exposed the values through the public API and diagnostics.

### Changed

- Bumped the calculation algorithm version to `1.1` because configured
  exclusions change live and historical calculation semantics.

## [1.3.6] - 2026-08-13

### Changed

- Project dashboard freshness now separates snapshot recency into latest
  operational backup, latest official weekly snapshot, and latest official
  monthly snapshot. The monthly row explicitly reports when no official monthly
  snapshot exists yet.

## [1.3.5] - 2026-08-13

### Added

- Project dashboard widgets now show the latest stored history snapshot timestamp,
  snapshot kind, period type, and period end when snapshot data exists. This is
  visible in both the project overview block and the project sidebar block, so
  users can judge the freshness of the displayed progress information without
  opening the history page.

### Validation

- Added hook and partial coverage for the dashboard snapshot freshness display.

## [1.3.4] - 2026-08-12

### Fixed

- Migration `002` is now safe for both fresh install and upgrade scenarios.
  Fresh installs where migration `001` already created `period_type` no longer
  attempt to add the column or uniqueness index a second time.
- Upgrades from older history schemas still add `period_type`, assign existing
  rows to `weekly`, replace the old `project_id + period_end` unique index, and
  preserve all historical snapshot rows.

### Validation

- Added migration strategy tests for fresh-install and upgrade schema shapes.

## [1.3.3] - 2026-08-12

### Fixed

- Monthly status no longer reports the first already-past monthly period as
  overdue when monthly history has just been introduced and a project has no
  monthly snapshots yet. The UI now waits for the current month-end snapshot.
- Monthly overdue detection still reports real gaps after monthly history has
  started for a project.

### Validation

- Full Redmine 6.1.2 plugin suite passed with `107 runs`, `513 assertions`, `0
  failures`, `0 errors`, and `0 skips`.
- Staging installation was confirmed with version `1.3.3`, monthly status
  `waiting`, next monthly period end `2026-09-30`, expected capture
  `2026-10-01`, and no fresh log errors.

## [1.3.2] - 2026-08-12

### Fixed

- Monthly history timeline now displays future-dated staging simulation
  snapshots whose stored official month is after the current real completed
  month.
- Monthly status advances to the month after the latest stored official monthly
  snapshot, avoiding a duplicate "next" period for an already captured month.

## [1.3.1] - 2026-08-12

### Added

- Dedicated weekly/monthly selector on the project `Progress history` page.
- Monthly status text on the project history page, including next monthly
  period end, expected capture date, days remaining, disabled state, and overdue
  state.
- Monthly digest section in collection notification emails. Runs that create
  monthly official snapshots report the actual monthly rows; ordinary runs
  report the next/overdue/disabled monthly status.

### Changed

- Weekly forecasts remain weekly-only and are hidden in monthly mode.
- The project history timeline is period-type aware while retaining the
  existing weekly default.

## [1.3.0] - 2026-08-12

### Added

- Monthly official project progress snapshots are now captured automatically
  whenever historical collection is enabled.
- Weekly and monthly official snapshots can coexist for the same `period_end`
  by using the new snapshot `period_type`.
- Historical in-process Public API methods under
  `ProjectPercentDone::PublicApi::V1`:
  - `history_capabilities`
  - `latest_official_snapshot`
  - `official_snapshot_for`
  - `official_snapshots_between`
  - `progress_at`
- Immutable historical API result objects with explicit unavailable reasons,
  including `period_not_completed` and `snapshot_missing`.
- Tests for monthly promotion, weekly/monthly coexistence, weekly UI isolation,
  forecast isolation, valid historical `0%`, and no weekly/live fallback.

### Changed

- Existing weekly history UI, timeline options, plan-change comparisons, and
  forecast calculations explicitly use weekly official snapshots only.
- Public API documentation now covers both live calculation and historical
  snapshot contracts.

### Compatibility

- Existing live calculation, REST response, and
  `ProjectPercentDone::PublicApi::V1.calculate` remain unchanged.
- Existing official history rows are migrated to `period_type = weekly`.
- Adds migration `002` to extend the plugin-owned snapshot table and uniqueness
  boundary.
- CSV and REST history exports remain deferred.

## [1.2.0] - 2026-07-16

### Added

- Optional daily operational and official weekly project progress snapshots.
- Project-type scope using a configurable single-value or multi-value list project custom field.
- Project-only or project-and-issue detail levels with age and inactive-project retention.
- Recovery of missed Sunday periods from the nearest operational snapshot within a 0-3 day tolerance.
- Gap-aware project history graph, paginated table, rolling/calendar/fiscal filters, and browser-local preferences.
- System-administrator-only historical issue details and per-project purge.
- Collection runs, diagnostics, preview, manual capture, cleanup dry-run, and test email actions.
- TO/BCC email reports, three notification levels, safe configurable subjects, disabled/recovery reporting, and delivery status.
- Daily snapshot, cleanup, and guarded project-purge rake tasks.
- English and Bulgarian help for all history settings and irreversible actions.
- Optional project start and planned end date custom fields, captured with field provenance in every snapshot.
- Calendar-day plan phases, elapsed-plan variance, and reported-time buckets before, within, and after the observed plan.
- First-observed and changed-plan markers, explicit pre-collection gaps, and guarded linear completion forecasts.
- Immediate loading of project-type values when the administrator changes the selected custom field.
- Rendering of blank or missing numeric settings with their documented defaults for legacy saved configurations.
- Chart and email settings visibility tied to the historical collection switch, with theme-resistant hidden styling.
- Run-level digest subject default with execution date, official period end, snapshot type, and run status; blank legacy subject settings receive the same default in the admin form.
- Valid settings submission restored by replacing nested diagnostic forms with independent Redmine POST actions; successful history-setting persistence now has controller coverage.
- Dedicated project history page and `Progress history` project-menu tab, keeping calculation details focused on the live result and its rationale.
- Clear no-official-snapshots notice and context-appropriate chart/change control labels on the project history page.
- Initial collection now skips old closed or archived projects that were never tracked; lightweight state markers remain for projects closed or archived after tracking began.
- Project menu entries now use Redmine's `view_project` permission, and history is also linked directly from the overview/sidebar progress block and calculation page.
- Hook-rendered overview/sidebar links now receive history availability as an explicit local, avoiding helper-context failures on project pages.
- Repeated same-day snapshot runs now keep numeric counters and finish successfully instead of recording per-project `TypeError` failures.
- Calculation and history actions now select their own Redmine project-menu items explicitly, so the active tab matches the displayed page.
- Protected staging-only demo-history rake task with preview, repeatable seed, and cleanup modes for graph, table, state, issue-detail, plan-change, anomaly, and forecast validation.
- The staging demo project now satisfies required project custom fields using defaults, allowed options, or format-appropriate synthetic values.
- Administration now shows generated daily snapshot rake and full cron commands, schedule guidance, detected runtime context, and copy controls when historical collection is enabled.
- The recommended daily collection example now runs at 00:05 (`5 0 * * *`).
- Reworked staging demo data into a coherent 60% project scenario: six phase-based issues, 200 estimated hours, 132 real time-entry hours, aligned plan dates, and project snapshots calculated from their issue-detail weights.
- The staging demo generator now safely absorbs snapshots created for its dedicated private demo project by normal admin or cron runs, while retaining strict project-name and demo-issue ownership checks.
- Historical collection visibility is now separate from collection enablement, with a default hidden mode for production shadow data collection, plus administrator-only and project-access display modes.

### Compatibility

- Existing live calculation, REST response, and Public API V1 contracts are unchanged.
- History is disabled by default.
- Adds three plugin-owned database tables through migration `001`.
- Plan dates are optional analysis inputs and never block snapshot collection.
- Forecasts are shadow indicators only; they do not change the live percentage or stored source data.
- CSV and REST history exports remain deferred.

## [1.1.1] - 2026-07-10

### Added

- Administration plugin settings now show accessible help icons for every
  setting, with concise English and Bulgarian guidance.
- Minimal settings help tooltip styling and keyboard/focus/tap behavior,
  aligned with the Budget Risk Monitor / Risk Monitor Pro help UX.

### Compatibility

- No calculation, REST, Public API V1, or Risk Monitor integration contract
  changes.
- No database migrations were added.

## [1.1.0] - 2026-07-01

### Added

- Versioned in-process public API at `ProjectPercentDone::PublicApi::V1`.
- Immutable capabilities and calculation result value objects.
- Raw and display progress values with explicit availability diagnostics.
- Eligible, estimated, unestimated, included, excluded-parent, and ignored counts.
- Estimate-presence coverage, known estimated hours, imputed weight, total
  applied weight, and known-weight percentage.
- Public API contract tests and settings normalization tests.

### Changed

- Centralized and normalized allowed calculation setting values.
- Exposed independent plugin, public contract, and calculation algorithm versions.

### Compatibility

- Existing UI and REST field names and meanings are unchanged.
- Calculation remains live, direct-project-only, and non-persistent.
- No database migrations were added.

## [1.0.2] - 2026-05-26

### Added

- Initial stable release.
- Project completion calculation based on issue `% Done`.
- Weighted calculation using issue estimates.
- Leaf issue calculation mode to avoid parent/child double counting.
- Configurable closed issue handling.
- Configurable unestimated issue handling.
- Project overview display.
- Project sidebar display.
- Optional project tab with calculation details.
- Optional REST API endpoint.
- Included and not included issue counters with filtered issue links.
- Calculation details page with formula, totals, included issue table, excluded issue table, reasons, and notes.
- Permission-aware details rendering for issue rows.
- English and Bulgarian translations.
- English fallback locale files for Redmine built-in locales.
- Summary/details calculation modes for better performance.
- Per-request memoization for project overview/sidebar rendering.

### Security

- The details page hides issue rows that are not visible to the current user.
- The UI documents that the final project percentage is calculated from all project issues, regardless of issue visibility.

### Notes

- Version 1.0.2 has no database migrations.
