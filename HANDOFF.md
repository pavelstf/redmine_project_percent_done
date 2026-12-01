# Project Handoff

## PPD 1.3.21 — production-approved on 2026-12-01

The standard plugin is deployed and verified. The staging-approved qa8 runtime was promoted byte for byte. It was built from a tested working-tree snapshot based on `afea85a3041cbcd133130d38641ab6c7f989c660`. The `v1.3.21` tag records the accepted runtime source in Git.

| Artifact | Size (bytes) | SHA-256 |
|---|---:|---|
| `redmine_project_percent_done-1.3.21-staging-20261128-qa8.zip` | 188790 | `a335cea787ab35315f56b2bfa9435bdaa03ef289405c8ea950784470e96c9790` |
| `redmine_project_percent_done-1.3.21-production-20261130.zip` | 188790 | `a335cea787ab35315f56b2bfa9435bdaa03ef289405c8ea950784470e96c9790` |
| `ppd-production-1.3.21-20261130-r6.zip` | 162123 | `0ae8d48147f6ad995f40de0cf5b3a4378342cd62fa050e432df29a782d0e330e` |

Runtime ZIP root and plugin ID are `redmine_project_percent_done`. Staging and production approval are documented separately. Production run #134 verified project #9 daily snapshot #5355 and official monthly snapshot #5410. See [production acceptance](docs/PRODUCTION_ACCEPTANCE_1.3.21.md) and [staging acceptance](docs/STAGING_ACCEPTANCE_1.3.21.md). Deployment-specific scripts, original reports with hosting paths, and operator archives are retained locally.

Remaining work is tracked in the [backlog](docs/BACKLOG.md).

## Earlier release records

## Current closeout — production-approved r3-text, 2026-11-25

- User confirmed production installation and UI OK. Full supplied output has
  TEXT_FIX_OK build=r3-text locales=50, ASSETS_OK verified_copies=2,
  AFTER_OK settings_preserved=true, PB/PPH provider matches on 8/9/10/19 and
  final production SUCCESS. Backup suffix: 20261125T103847Z-2862087.
- UI evidence is from two different projects: PPD 40% / PB 40.0% with zero
  budget (5 included/0 excluded), and PPD 30% / PB 29.7% (364 included/214
  excluded). Correct global-parent exclusion explanation is visible.
- Both environments now run approved 1.3.20 r3-text/algorithm 1.2. Package
  names/hashes below remain valid. Original r2 and r3-text ZIPs are immutable.
- Current backlog is docs/BACKLOG.md. PPD-OPS-01 closed on 2026-11-26:
  natural production cron run 129 created 55 daily snapshots (5025..5079),
  all algorithm 1.2/source PPD 1.3.20/complete evidence, correct Sofia period.
  See docs/PPH_CRON_ACCEPTANCE_20261126.md. Older pending-capture notes below
  are historical; weekly/monthly promotions are outside this acceptance scope.
- This current section supersedes pending/local-only wording in historical
  sections below. Repository closeout is authorized: commit and push source,
  tests, runbooks and QA reports; keep local runtimes/output/ZIPs ignored.

## Latest packages — 1.3.20 r3-text, 2026-11-25

- Locale-only follow-up installed and accepted on staging; production r3-text
  remains prepared, not deployed. User confirmed staging UI OK on 2026-11-25.
  Terminal output confirms TEXT_FIX_OK locales=50, ASSETS_OK, AFTER_OK with
  preserved settings, PB/PPH matches on 8/9/10/19 and final staging SUCCESS.
  Staging backup suffix: 20261125T103325Z-2836617.
  Runtime version remains 1.3.20, algorithm 1.2. Exactly 50 locale note files
  plus QA_MANIFEST.json differ from accepted r2; application logic is identical.
- Staging handoff: redmine_project_percent_done-1.3.20-staging-handoff-20261125-r3-text.zip,
  123256 bytes, SHA256 C5477EC256A6DD2A7DC2CF741FE9B58A83286684D97F69D0624977B2871510A8.
- Production handoff: redmine_project_percent_done-1.3.20-production-handoff-20261125-r3-text.zip,
  123313 bytes, SHA256 22B6F153A554C393A4DA72D94AD4FC4BAB4E637D48CB903B4C7FEB733486CDB7.
- Both runtime ZIPs are identical: 170069 bytes,
  SHA256 0C531E9EAC90267121DA3AC4CC1B5CE0F7BF3CA05A8BE5CE8DFACAD1D48656EA.
- Self-contained install/rollback scripts are scripts/{staging,production}/
  ppd-{target}-{install,rollback}-1.3.20-r3-text.sh. Proven FileUtils refresh
  is used for both environments. Each handoff includes its own instructions,
  checksums and manifest. Require TEXT_FIX_OK build=r3-text locales=50.
- Packaged-archive workflows passed 10 checks per target from existing 1.3.19
  and again 10 per target from existing 1.3.20 (40 total). Rails/DB mocked;
  real filesystem/backup/asset operations. Full runtime suite remains the
  immediately preceding 165 runs/1084 assertions/zero failures/errors/skips.
- Builder scripts/build_textfix_deployment.py preserves original ZIPs and
  records the uncommitted locale overlay transparently; no new Git tag implied.
  Validate staging before using the identical production runtime.

## Current state — production installation verified, 2026-11-25

- User supplied complete production p1 output and UI screenshots. Upgrade from
  PPD 1.3.19/algorithm 1.1 to 1.3.20/algorithm 1.2 completed successfully.
  BEFORE_OK, ASSETS_OK verified_copies=2, AFTER_OK settings_preserved=true and
  final SUCCESS are present. Runtime manifest hashes verified; no new matching
  application-log errors were printed. cPanel Bundler preludes did not prevent
  successful Rails execution in this supplied run.
- PB 0.1.8 and PPH 0.7.2 loaded; PB progress enabled. PB/PPH provider checks
  passed for projects 8/9/10/19 and PPD legacy history guard passed.
- Real production UI: DI-221 PPD 88% / PB 87.9%, 22 included/1 excluded,
  weight 1996h; DI-249 PPD 40% / PB 40.0%, 5 included/0 excluded, weight 40h,
  zero budget. Overview and calculation details agree.
- Existing PPH snapshot #4893 (capture 2026-11-23) opens with complete evidence;
  this predates the upgrade and does not validate a new algorithm-1.2 capture.
  Next scheduled capture remains to be observed; no manual backfill requested.
- Backup suffix: 20261125T100650Z-2656142. Code, assets and DB backups are under
  /home/gcrbgcaa/redmine/plugins with the production backup naming in the runbook.
- A local follow-up corrects the outdated Calculation details parent note in
  all 50 locale files (EN/BG plus English compatibility text). Parents are
  excluded regardless of the children's project. Calculation behavior, version
  and existing accepted ZIPs are unchanged. This text fix is not deployed or
  included in the previously delivered production ZIP.
- Follow-up test isolation: the NULL-coordinate overview regression now sets
  issue_done_ratio=issue_field before creating its fixtures, so a default
  status-derived ratio cannot overwrite the intended 70% fixture on creation.
  Hooks tests also rebuild Redmine's global hook-instance cache: diagnostics
  found a correct 70.0 calculation but a cached listener list missing PPD in
  full-suite runs. Final Redmine 6.1.2 suite: 165 runs/1084 assertions,
  0 failures/0 errors/0 skips; focused controller 17/148 and hooks 6/24 passed.

## Historical production preparation — 2026-11-25

- User confirmed staging OK and that PPD 84% / PB 83.7% are the same project.
  Finish output confirmed assets hashes, PPD 1.3.20/algorithm 1.2, PB 0.1.8,
  PPH 0.7.2 and provider matches. Earlier pending-staging statements below are
  historical and superseded by this acceptance.
- Production operator p1: release_packages/redmine_project_percent_done-1.3.20-production-handoff-20261125-r2-p1.zip,
  128792 bytes, SHA-256 797C8F8A6AEA69A008AC41F02711B8630A0E92417768A71E1B044E4A0DEB3387.
  Includes runtime ZIP, self-contained install/rollback, README, checksums, manifest.
- Runtime is byte-identical to accepted staging r2: 169409 bytes,
  SHA-256 FA3B218167DAEC4996486BB22D6D0F1D0B5FFC3CC0952DCFD2C1F1B923B60F67.
  Source remains qa-v1.3.20-r2 at f763c17. No new runtime changes or version bump.
- Production root /home/gcrbgcaa/redmine; Ruby venv
  /home/gcrbgcaa/rubyvenv/redmine612build/3.2. Manual user deployment only.
  See docs/PRODUCTION_RUNBOOK_1.3.20_R2.md and scripts/production/.
- Ten complete operator checks passed from the packaged ZIP in isolated Linux
  fixtures, including install/rollback and failures; Rails/DB mocked. Bash/Ruby
  syntax and LF/helper/hash checks passed. Runtime suite evidence remains
  165 runs/1084 assertions/0 failures/0 errors/0 skips for the same runtime bytes.
- Production execution, live MySQL backup and HTTP/UI acceptance remain pending.
  No remote actions, commits or pushes were performed for this preparation.

## Historical staging handoff — 2026-11-25

- User executed op3: PPD 1.3.20/algorithm 1.2 and AFTER_OK were confirmed,
  with preserved settings and provider reads, but /dev/fd asset refresh failed.
  One-line companion lookup also misreported registration. Full staging/UI
  acceptance is pending; do not infer it from the final SUCCESS alone.
- Finish assets without reinstalling or replacing the original backup marker:
  scripts/staging/ppd-staging-finish-1.3.20-r2.sh. It uses no process substitution
  and prints corrected registry/PB settings. Follow docs/STAGING_SMOKE_1.3.20_R2.md.

- Current operator revision is op3, in the `...-staging-handoff-20261125-r2-op3.zip`
  archive. Install/rollback embed their Ruby checks under /tmp and do not look
  up helper files after changing cwd. Nine sandbox workflow checks passed;
  see TESTING_LOG.md for exact scope. Original r2 runtime bytes are unchanged.
  Scripts support preflight-only; real GCR execution is still pending.

- The r2 QA report closes R-01..R-03 and reports no new functional defects.
- Informative N-01 is deferred as PPD-N-01 in docs/BACKLOG.md by owner request.
  No invalid_hierarchy implementation is included in the staging runtime.
- Staging package is a byte-for-byte promotion of the accepted r2 install ZIP:
  redmine_project_percent_done-1.3.20-staging-20261125-r2.zip, 169409 bytes,
  SHA-256 FA3B218167DAEC4996486BB22D6D0F1D0B5FFC3CC0952DCFD2C1F1B923B60F67.
- Deployment instructions: docs/STAGING_RUNBOOK_1.3.20_R2.md; install/rollback
  scripts and Rails verifier are under scripts/staging/. An operator handoff ZIP
  in release_packages/ includes the runtime ZIP and all required operator files.
- Scripts are for manual execution on GCR staging only. No deployment, DB backup
  or remote command was executed by the agent. MySQL/host behavior is pending.
- Runtime remains QA tag qa-v1.3.20-r2 at f763c17; only local backlog/docs/operator
  files changed after the tag. Do not rebuild accepted runtime for these docs.
- Local promotion and script syntax/checksum checks are in TESTING_LOG.md;
  generated artifact evidence is output/staging-1.3.20-r2/verification.json.

## Current continuation state — 2026-11-25 / QA 1.3.20 r2

This section supersedes the historical continuation records below.

- R-01..R-03 from repeat QA are addressed: NULL hierarchy bounds are safely
  excluded; source text is LF with a Git policy; historical 1.3.19 changelog
  restored. No data repair or historical snapshot rewrite was performed.
- Plugin/algorithm remain 1.3.20/1.2. Build identifier: r2, dated 2026-11-25.
- Branch codex/qa-1.3.20; local immutable QA ref `qa-v1.3.20-r2` identifies
  the tested implementation. Resolve its exact commit from Git or the package
  manifest. QA ref is separate from production release approval.
- Focused R-01 regression suite: 8 runs, 199 assertions, 0 failures/errors/skips.
  Full suite: 165 runs, 1084 assertions, 0 failures/errors/skips, exit 0.
  Details are recorded in TESTING_LOG.md and the bundle.
- Rebuild: `python scripts/build_qa_package.py --ref qa-v1.3.20-r2` after the
  complete suite log/exitcode and benchmark exist in output/qa/1.3.20-r2/.
  Builder reads committed Git blobs, requires LF source and workspace equality,
  checks successful test process status and fixes ZIP entry timestamps/modes.
- Previous ZIPs and QA input PDFs are preserved. Generated logs/artifacts remain
  ignored; input `QA reports/` remains untracked and outside the QA commit.
- No remote push, server deployment or production tag is part of this task.
- Environment-specific staging gates from docs/QA_1.3.20.md remain pending.

## Current continuation state — 2026-11-24 / QA 1.3.20

This section supersedes the older continuation and relocation records below.

- Branch `codex/qa-1.3.20`, based on `6c76e30`; implementation is local and
  uncommitted. Do not infer a release commit/tag from the base hash.
- Plugin 1.3.20, algorithm 1.2, public contract 1.0, evidence schema 1.0.
- PPD-01..08 remediation and acceptance criteria: `docs/QA_1.3.20.md`.
- User explicitly approved excluding all parents, including cross-project
  parents. Exact Rational aggregation fixes floor/ceil without arbitrary epsilon.
  Evidence hierarchy is consistent; direct-project row scope is preserved.
- Legacy history remains intact. Migration 002 down refuses before changing
  schema/data; ordinary rollback restores code/assets and retains tables.
- Focused QA tests: 6 runs / 172 assertions; full suite: 162 runs / 1054 assertions;
  both 0 failures, 0 errors, 0 skips, exit 0. See TESTING_LOG.md.
- QA bundle builder: `scripts/build_qa_package.py`. Runtime-only install ZIP
  and full source ZIP are separate, with per-file hashes and a working snapshot
  digest. Private ignored files and input QA reports are not packaged.
- QA input PDF remains untracked in `QA reports/`; do not remove it or stage
  it incidentally. Generated logs/packages remain ignored.
- Synthetic CPU performance improved for large datasets; MySQL/MariaDB,
  actual PB/PPH, deployed UI, SMTP/cron and real-project performance are still
  explicit staging/re-QA gates. No server deployment has been performed.
- No automatic commit/push/tag is part of this QA preparation request.

## Current continuation state — 2026-11-17

This section supersedes the pre-relocation record below. That record is retained
as historical evidence; its old paths, outstanding migration steps, documentation
warnings, and instructions to leave this file uncommitted no longer describe the
current checkout.

- Checkout: `C:\Codex Projects\Redmine Development\Redmine Project Percent Done Plugin`.
- Branch: `main`; source baseline: `42bfd605a9b42a9d4fac6a4f167a95ed34d2537a`.
  The current documentation closeout is a subsequent commit; inspect Git for its
  final hash. The remote baseline was verified before closeout.
- Plugin `1.3.19`, public contract `1.0`, algorithm `1.1`, evidence schema `1.0`.
  No application code, version, deployment, or release-tag changes in this session.
- Shared Redmine 6.1.2 plugin junction now targets this checkout. Setup reused
  Ruby 3.3.11 and Bundler 2.5.22, without installing dependencies.
- Full suite from this location, with normal database preparation:
  **153 runs, 867 assertions, 0 failures, 0 errors, 0 skips**, exit code 0,
  41.582332 seconds. Duplicate-constant warnings did not prevent success.
- Static checks passed: 61 Ruby/Rake/RSB files, 50 locale YAML files, manifest,
  10 ERB templates, and repository PowerShell scripts.
- README and Public API documentation now describe opt-in evidence and the
  exact PPH coexistence conditions. Local documentation links were checked.
- Both 1.3.19 staging/production ZIPs remain local and ignored, 338725 bytes
  each, matching SHA-256
  `E419160AFEC56D458DFC8E95E596A80410FD3BCD6CED67A133C7D6A0F35F4C11`.
- Removed the temporary 1.3.19 package staging after verifying all 183 files
  byte-for-byte against the preserved production ZIP. Approved release ZIPs
  and private ignored context files remain local. Browser output is ignored.
  No runtime belongs in this repo.
- User authorized cleanup, committing this handoff and documentation, and
  pushing to the existing GitHub repository. No new release is being created.

Read `AGENTS.md`, `.redmine-test.yml`, `docs/HANDOFF_1.3.19.md`, and
`docs/PUBLIC_API_V1.md` before continuing. Keep suites sequential on the shared
SQLite runtime. No code work is currently in progress. Legacy history/table
removal remains deferred; history UX work belongs in the separate PPH repo and
requires inspecting its current state first. No server was revalidated here.

## Historical pre-relocation record

The remainder was written before the move and is not the current task list.

# Project Handoff and Windows Relocation (historical)

Prepared: 2026-11-17 (Europe/Sofia). Scope: this Project Percent Done checkout.

## 1. Project Overview

Redmine Project Percent Done (PPD), plugin ID/folder
`redmine_project_percent_done`, calculates current project completion from issue
done ratios and configurable weights. It provides overview/sidebar widgets,
calculation details, CSV diagnostics, an optional REST endpoint, and an in-process
public API for other plugins. The primary test target is Redmine 6.1.2; broader
Redmine 5.x/6.x compatibility is a documented aim, not a fresh certification.

Technology: Ruby, Rails through the host Redmine installation, ActiveRecord,
ERB, CSS, locale YAML, PowerShell test wrappers, and Redmine test infrastructure.
There is no standalone application server/build in this checkout; it is loaded
by Redmine. SQLite is used by the shared local test setup; deployment databases
belong to their Redmine environments.

Important directories:

- `init.rb`: Redmine registration, permissions/settings, version registration.
- `lib/project_percent_done.rb`: plugin identity/version and initialization.
- `lib/project_percent_done/`: calculator, settings, public API and legacy history.
- `lib/tasks/`: guarded rake tasks, including legacy history operations.
- `app/`: controllers, views, models, helpers, hooks and mail-related surfaces.
- `assets/`: plugin CSS and other browser assets.
- `config/`: routes/locales and other plugin configuration.
- `db/migrate/`: plugin-owned legacy history schema migrations.
- `test/`: unit and functional regression tests.
- `scripts/`: shared-runtime wrappers and migration check helper.
- `docs/`: calculation/API documentation, cleanup inventory, release handoffs/runbooks.
- `release_packages/`: ignored local ZIP archives; not restored by cloning Git.
- `tmp/`: ignored package staging material; not required source.
- `output/`: local browser-output directory; review contents before transferring.

## 2. Current Implementation Status

Verified code version: PPD `1.3.19`, algorithm `1.1`.

Completed functionality includes weighted live calculation, configurable parent,
closed/unestimated issue behavior, included/excluded diagnostics, issue-visible
detail/CSV rows, English/Bulgarian localization, and public API V1. Calculation
aggregates remain project-wide even when some issues are private to the viewer.

The latest release adds `calculate(:project => project, :include_evidence => true)`.
Its `to_h` provides project ID, availability/progress/coverage, nested `metrics`,
`warnings`, `provider_metadata`, and `issue_evidence`. Evidence includes scalar
issue/status/tracker/assignee fields, weights, inclusion/exclusion, hierarchy,
closure and notes. Evidence schema version is `1.0`. Default calculation retains
its previous shape without issue rows. Treat evidence as trusted in-process data,
not a substitute for authorization when presenting personal/private issue data.

Project Progress History (PPH) is a separate plugin/repository and owns current
history collection/display in the approved GCR deployment. PPD retains legacy
history functionality and coexistence guards for compatibility and rollback.
The companion PPH `0.2.2` integration persisted issue evidence into
`project_progress_history_issue_snapshots`, with extra fields in `notes_json`.

No application implementation is in progress in this checkout. Historical legacy
cleanup is deliberately incomplete; destructive table removal was not approved.
The requested next UX/UI work belongs in the separate PPH project.

## 3. Important Decisions

- PPD owns current progress calculation; PPH consumes the public API and owns
  history. Direct dependence on PPD private calculators/tables was avoided to
  preserve an integration boundary.
- Evidence is opt-in so existing API consumers retain compatible behavior and
  avoid unnecessary issue-row payloads. Replacing the default result shape was
  not chosen.
- Public contract/evidence/algorithm versions are separate from plugin releases.
  Current documented public contract is `1.0`; algorithm remains `1.1`.
- Progress uses direct project issues, not recursively aggregated subprojects.
  Leaf-only scope avoids double counting parents by default.
- Preserve old history settings/tables and coexistence guards. Dropping data or
  re-enabling competing legacy collection is outside this release scope.
- Production ZIPs were byte-for-byte promotions of user-approved staging ZIPs.
- Keep Redmine, Ruby, gems and test databases outside this repository. Run suites
  sequentially against the shared SQLite runtime to avoid lock/table contention.
- History UX changes should respect Redmine styling, avoid a heavy frontend
  framework, and preserve calculation/provider semantics.

## 4. Current Working State

Observed before creating this file:

- Branch: `main`, tracking `origin/main`.
- HEAD: `42bfd605a9b42a9d4fac6a4f167a95ed34d2537a`
  (`Add v1.3.19 release handoff`).
- Read-only remote lookup confirmed the same commit for remote `main`.
- Release implementation commit: `99db8af`; recorded release tag: `v1.3.19`.
- Working tree was clean; no tracked or ordinary untracked changes.
- One registered worktree: `C:/Codex Projects/Project Percent Done Plugin`.
- This task adds root `HANDOFF.md` as an uncommitted document. No branch/history
  changes are authorized for this task. Copy it explicitly if using a fresh clone.

Ignored local material includes `release_packages/`, `tmp/`, `master-prompt.md`,
`REDMINE_HOSTING_CONFIGURATION.md`, and `GITHUB_PUBLISHING_CONTEXT.md`. These
files were not reproduced here; review them privately before migration/sharing.
Git clean status alone does not mean ignored files are backed up remotely.

## 5. Environment and Dependencies

Read `AGENTS.md` and `.redmine-test.yml` first. The manifest specifies plugin
`redmine_project_percent_done` and Redmine `6.1.2`.

The wrappers locate the shared `redmine-plugin-test-runtime` skill via an
environment override, the user's Codex skills directory, or the relative sibling
`../../Codex-Skills/skills/redmine-plugin-test-runtime`. Windows requires working
Ruby, Bundler and the runtime's native dependencies. See that skill for the pinned
Ruby profile and MSYS2/SQLite DLL troubleshooting.

From the new project directory, use:

```powershell
Get-Content AGENTS.md
Get-Content .redmine-test.yml
& .\scripts\setup_redmine_test_runtime.ps1
& .\scripts\run_redmine_plugin_tests.ps1
& .\scripts\run_redmine_plugin_tests.ps1 -Test "plugins/redmine_project_percent_done/test/unit/project_percent_done/public_api_v1_test.rb"
```

Allow normal test DB preparation/migrations. Use `-SkipDatabasePrepare` only for
a known-current database. Run the full suite before subsequent release/handoff.
Do not run multiple plugin suites concurrently against the same test database.

Inside a suitable Redmine root, the equivalent commands are:

```bash
bundle exec rake redmine:plugins:migrate RAILS_ENV=test
bundle exec rake redmine:plugins:test NAME=redmine_project_percent_done RAILS_ENV=test
```

For installation, place/link the checkout at
`<RedmineRoot>/plugins/redmine_project_percent_done`, install dependencies through
the host Redmine bundle, run the standard plugin migrations in the intended
environment, and restart Redmine. For local interactive development, use the
host's configured Rails server (typically `bundle exec rails server` from its
root). This task did not start a server or inspect a local development database.
Use existing deployment runbooks for server-specific production commands.

Relevant environment-variable names only:
`REDMINE_PLUGIN_TEST_SKILL_ROOT`, `REDMINE_TEST_RUNTIME_ROOT`, `MSYS2_PATH`,
`RAILS_ENV`, `REDMINE_ROOT`, `BUNDLE_APP_CONFIG`, `BUNDLE_USER_HOME`,
`BUNDLE_USER_CACHE`, `GEM_HOME`, `GEM_PATH`, `VIRTUAL_ENV`, `PATH`,
`PLUGIN_PATH`, `DATABASE_PATH`, `DRY_RUN`, `PROJECT`, `ACTION`, `CONFIRM`.
The companion history operational workflow also uses `ALL_PROJECTS`,
`PERIOD_TYPE`, `SNAPSHOT_KIND`, and `TRIGGERED_BY`.

## 6. Known Issues, Limitations and Risks

- README still describes older PPD-owned collection/history and aggregate-only
  API behavior. `docs/PUBLIC_API_V1.md` has a stale plugin-release table entry
  `1.3.17`, despite documenting optional evidence. Prefer current code,
  `docs/HANDOFF_1.3.19.md`, `TESTING_LOG.md`, and the coexistence inventory when
  resolving these inconsistencies. No documentation beyond this file was edited.
- In the October PPH UI, Sunday `2026-10-11` appeared as `missing` in weekly
  official history despite a daily operational snapshot existing. Timeline and
  promotion used different same-Sunday cutoffs. Weekly promotion was due on the
  following capture day. This was accepted as a UX issue for PPH follow-up;
  Monday's actual promotion was not verified in this conversation.
- October PPH `0.2.2` is historical context, not a verified current PPH version
  on 2026-11-17. Inspect that repository before beginning its UX work.
- cPanel emitted a Bundler GemNotFound prelude before successful intended Rails
  output. Treat it as nonblocking only when the intended operation demonstrably
  completes. Do not ignore future genuine dependency failures.
- Current shell emits an InitializeDefaultDrives/FileSystem-provider warning.
  Read-only Git/file inspection still succeeded. Test execution evidence for
  this handoff is recorded below; do not infer fresh runtime health from old runs.
- Evidence contains assignee/contact and potentially private issue information;
  preserve appropriate permissions in downstream display/export work.

## 7. Recent Work and Validation Evidence

The earlier conversation implemented PPD optional evidence and companion PPH
consumption/persistence, packaged both, corrected runbook table/signature errors,
validated staging then production, and pushed release/handoff commits.

Recorded October tests (historical successful runs, not reruns on today's date):

- PPD full suite: 153 runs, 867 assertions, 0 failures, 0 errors, 0 skips.
- PPD public API focused suite: 18 runs, 172 assertions, 0 failures, 0 errors,
  0 skips.
- Companion PPH full suite: 141 runs, 907 assertions, 0 failures, 0 errors,
  0 skips. An invalid parallel SQLite run was discarded; sequential runs passed.

User-confirmed production on 2026-10-11: install success, UI without observed
500 errors, PPH Run ID 84 processed 54 projects and created 54 daily operational
snapshots with zero failures/unavailable and notification delivered. Production
snapshot IDs 2249-2258 showed source version `1.3.19`, schema `1.0`, issue rows.
Staging evidence included IDs 2278-2287. These are historical server observations;
no remote deployment/database check was performed for this migration task.

PPD staging and production package names:
`redmine_project_percent_done-1.3.19-staging-20261011-evidence-api.zip` and
`redmine_project_percent_done-1.3.19-production-20261011-evidence-api.zip`.
Recorded size: 338725 bytes each. Recorded SHA-256:
`E419160AFEC56D458DFC8E95E596A80410FD3BCD6CED67A133C7D6A0F35F4C11`.
Both filenames are still present locally. Hashes were not recomputed in this task.

Migration-task test attempt: the shared runner and setup script both failed
during Ruby parsing of the manifest in the sandbox, before any test executed.
The approved external-runtime retry completed successfully on 2026-11-17:
153 runs, 867 assertions, 0 failures, 0 errors, 0 skips (47.363293 seconds).
The runner used normal database preparation, without SkipDatabasePrepare.
Duplicate-constant warnings from other plugins/junction aliases appeared but
the PPD suite completed with exit code zero. A pre-test runtime failure has no
valid run/assertion/failure/skip totals.

## 8. Prioritized Next Steps

1. Copy the project, including this uncommitted file and `.git` if preserving
   local history, to the chosen Windows destination. No destination was specified.
2. Open a new Codex conversation bound to the new directory; read this file,
   `AGENTS.md`, `.redmine-test.yml`, and `docs/HANDOFF_1.3.19.md`.
3. Repoint/recreate external test links and validate the full suite from the new
   location before further development.
4. Check the separate PPH checkout's current branch/version/handoff. Continue
   UX/UI work there: official vs operational explanation, readable status badges,
   progress/summary presentation and clear missing/not-observed states. Begin
   with an audit and plan as requested previously.
5. In a separately authorized PPD documentation task, reconcile stale README/API
   version descriptions with the current integration and coexistence behavior.

## 9. Migration Considerations

Current absolute project path: `C:\Codex Projects\Project Percent Done Plugin`.
The sole Git worktree uses this directory; no linked worktrees were reported.
Keep hidden `.git` when copying; Git metadata should be reviewed after relocation.

Verified external junction:
`C:\RedmineTestRuntimes\redmine-6.1.2\plugins\redmine_project_percent_done`
targets the OLD project path above. Copying this repo does not update that
junction. Inspect the target before testing; use shared setup tooling to repair
the link and verify it now targets the new directory. Never recursively delete
the target source directory when replacing a junction.

The shared runtime, portable Ruby, gems, SQLite test DBs and Codex skills are
external. They are not carried by this repo. Reuse/rebuild them via the shared
skill after relocation; keep them outside the new checkout too. The migration
check helper defaults to `C:\RedmineTestRuntimes\redmine-6.1.2` and may need its
`RuntimeRoot` argument overridden.

Wrapper scripts resolve the project relative to their own location, but skill
discovery depends on the user profile or sibling Codex-Skills layout. Moving to
another computer/user may require installing the shared skill or setting the
documented override variables. Codex workspace permissions/context must also be
re-established by opening the new directory.

The sibling PPH path used earlier was
`C:\Codex Projects\Redmine Project History Plugin`; it is a separate repository,
not a vendored dependency. Migrate it separately if needed. Embedded old paths in
historical docs/runbooks are evidence, not portable installation settings.

Ignored ZIPs/local context files do not appear in a clone. Copy release archives
separately if wanted; generated `tmp/` package staging is optional. No files were
deleted or moved by this task. Review ignored local context files for sensitive
data before transferring them elsewhere. Credentials are deliberately omitted
from this handoff. Production databases, settings, server virtualenvs and cron
are independent of the local checkout and should not be modified for this move.

## 10. Verification Checklist

- Confirm the destination includes `HANDOFF.md`, `AGENTS.md`, source/tests,
  `.redmine-test.yml`, and `.git` if doing a complete directory copy.
- Run `git status --short --branch`, `git log -1 --oneline`, and
  `git worktree list`; expect the recorded HEAD and only intended local changes.
- Check remote URL remains the intended PPD repository:
  `https://github.com/pavelstf/redmine_project_percent_done.git`.
- Verify the test plugin junction resolves to the NEW checkout.
- Resolve shared skill, Ruby/Bundler/native dependencies; run setup if required.
- Run full tests with migrations and record exact totals. Avoid concurrent
  suites sharing the same SQLite runtime.
- If using a local Redmine server, verify registration/version, overview/sidebar,
  calculation details, settings, and public API evidence/default modes.
- Preserve archives deliberately; compare to recorded hashes when copying ZIPs.
- Confirm any PPH checkout independently before undertaking history UI work.

The filesystem relocation notes above are historical. Current deployment and
repository closeout status is recorded at the top of this document.
