param(
  [int[]]$Seeds = @(222, 28806, 18926),
  [switch]$SkipDatabasePrepare
)
$ErrorActionPreference = 'Stop'
$RuntimeRoot = if ($env:REDMINE_TEST_RUNTIME_ROOT) { $env:REDMINE_TEST_RUNTIME_ROOT } else { 'C:\RedmineTestRuntimes' }
$EvidencePath = Join-Path $RuntimeRoot 'qa_artifacts/ppd-1.3.21'
New-Item -ItemType Directory -Force -Path $EvidencePath | Out-Null
$Loader = Join-Path $EvidencePath 'qa8-seeded-loader.rb'
$Ruby = @'
ARGV.shift # The shared runner passes the loader path as its first argument.
ARGV.concat(['--seed', ENV.fetch('PPD_TEST_SEED')])
files = Dir[File.join(ENV.fetch('REDMINE_ROOT').tr('\\', '/'), 'plugins/redmine_project_percent_done/test/**/*_test.rb')].sort
abort 'No plugin test files found' if files.empty?
require File.join(ENV.fetch('REDMINE_ROOT'), 'test/test_helper')
Redmine::Plugin.migrate('redmine_project_percent_done')
table = ActiveRecord::Base.connection.pool.schema_migration.table_name
versions = ActiveRecord::Base.connection.select_values("SELECT version FROM #{ActiveRecord::Base.connection.quote_table_name(table)}")
abort 'Expected recorded migration 4' unless versions.include?('4-redmine_project_percent_done')
files.each do |file|
  require File.expand_path(file)
end
'@
[IO.File]::WriteAllText($Loader, $Ruby.Replace("`r`n", "`n"), [Text.UTF8Encoding]::new($false))
$SavedSeed = $env:PPD_TEST_SEED
$Prepared = [bool]$SkipDatabasePrepare
try {
  foreach ($Seed in $Seeds) {
    $env:PPD_TEST_SEED = [string]$Seed
    $Log = Join-Path $EvidencePath "qa8-seed-$Seed.log"
    if ($Prepared) {
      & (Join-Path $PSScriptRoot 'run_redmine_plugin_tests.ps1') -Test $Loader -SkipDatabasePrepare *> $Log
    } else {
      & (Join-Path $PSScriptRoot 'run_redmine_plugin_tests.ps1') -Test $Loader *> $Log
    }
    $Code = $LASTEXITCODE
    [IO.File]::WriteAllText((Join-Path $EvidencePath "qa8-seed-$Seed.exitcode"), [string]$Code)
    Get-Content -LiteralPath $Log -Tail 8
    if ($Code -ne 0) { throw "Seed $Seed failed; see $Log" }
    $Content = Get-Content -LiteralPath $Log -Raw
    if ($Content -notmatch "Run options: --seed $Seed" -or
        $Content -notmatch '(?m)^19[0-9] runs, \d+ assertions, 0 failures, 0 errors, 0 skips\s*$') {
      throw "Missing successful full-suite summary for seed $Seed; see $Log"
    }
    $Prepared = $true
  }
} finally {
  $env:PPD_TEST_SEED = $SavedSeed
}
