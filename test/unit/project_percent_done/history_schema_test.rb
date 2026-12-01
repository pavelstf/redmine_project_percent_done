require File.expand_path('../../test_helper', __dir__)
require Rails.root.join('plugins/redmine_project_percent_done/db/migrate/001_create_project_percent_done_history')
require Rails.root.join('plugins/redmine_project_percent_done/db/migrate/003_align_history_reference_types')

class HistorySchemaTest < ActiveSupport::TestCase
  class IsolatedRecord < ActiveRecord::Base
    self.abstract_class = true
  end

  def test_fresh_history_migration_is_repeatable_and_keeps_rows_and_foreign_keys
    skip 'Isolated SQLite DDL check; MySQL/MariaDB fresh migration is verified separately' unless ActiveRecord::Base.connection.adapter_name.match?(/sqlite/i)
    IsolatedRecord.establish_connection(:adapter => 'sqlite3', :database => ':memory:')
    connection = IsolatedRecord.connection
    connection.create_table(:projects, :id => :integer)
    migration = CreateProjectPercentDoneHistory.new
    migration.suppress_messages { migration.exec_migration(connection, :up) }
    connection.execute("INSERT INTO project_percent_done_collection_runs (source,status,started_at,created_at,updated_at) VALUES ('test','successful',CURRENT_TIMESTAMP,CURRENT_TIMESTAMP,CURRENT_TIMESTAMP)")
    migration.suppress_messages { migration.exec_migration(connection, :up) }
    assert_equal 1, connection.select_value('SELECT COUNT(*) FROM project_percent_done_collection_runs').to_i
    assert connection.foreign_key_exists?(:project_percent_done_snapshots, :project_percent_done_collection_runs, :column => :collection_run_id)
    assert connection.foreign_key_exists?(:project_percent_done_snapshots, :project_percent_done_collection_runs, :column => :officialized_by_run_id)
    assert connection.foreign_key_exists?(:project_percent_done_issue_snapshots, :project_percent_done_snapshots)
    assert_raises(ActiveRecord::IrreversibleMigration) { AlignHistoryReferenceTypes.new.down }
  ensure
    IsolatedRecord.connection_pool.disconnect! if IsolatedRecord.connected?
  end
end
