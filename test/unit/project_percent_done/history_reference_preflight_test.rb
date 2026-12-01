require File.expand_path('../../test_helper', __dir__)
require Rails.root.join('plugins/redmine_project_percent_done/db/migrate/003_align_history_reference_types')

class HistoryReferencePreflightTest < ActiveSupport::TestCase
  Column = Struct.new(:name, :limit, :sql_type, :null)

  class ReadOnlyConnection
    attr_reader :queries
    def initialize(counts = {})
      @counts, @queries = counts, []
    end
    def adapter_name; 'Mysql2'; end
    def select_rows(_sql); (ProjectPercentDoneHistoryDatabaseSafety::TABLES + ['projects']).map { |table| [table, 'InnoDB'] }; end
    def foreign_keys(_table); []; end
    def columns(table)
      table = table.to_sym
      columns = [Column.new('id', 8, 'bigint', false)]
      columns << Column.new('project_id', 4, 'int', false) if table == :project_percent_done_snapshots
      AlignHistoryReferenceTypes::REFERENCES.each do |source, field, _target|
        columns << Column.new(field.to_s, 4, 'int', true) if source == table
      end
      columns
    end
    def quote_table_name(table); "`#{table}`"; end
    def quote_column_name(column); "`#{column}`"; end
    def select_value(sql)
      return 'DEFAULT' if sql.include?('information_schema.ENGINES')
      raise 'Non-read SQL in preflight' unless sql.start_with?('SELECT COUNT(*)')
      @queries << sql
      @counts.each { |field, count| return count if sql.include?('LEFT JOIN') && sql.include?("child.`#{field}`") }
      0
    end
    def select_values(sql)
      raise 'Unbounded example query' unless sql.start_with?('SELECT') && sql.end_with?('LIMIT 3')
      [11, 22, 33]
    end
  end

  def test_orphans_in_last_reference_abort_before_first_ddl_and_check_all_references
    connection = ReadOnlyConnection.new(:project_percent_done_snapshot_id => 3)
    migration = AlignHistoryReferenceTypes.new
    migration.stubs(:connection).returns(connection)
    migration.expects(:change_column).never
    migration.expects(:add_foreign_key).never
    migration.expects(:remove_foreign_key).never
    error = assert_raises(RuntimeError) { migration.up }
    assert_includes error.message, 'project_percent_done_issue_snapshots.project_percent_done_snapshot_id'
    assert_includes error.message, 'orphan_count=3'
    assert_includes error.message, 'before DDL'
    assert_includes error.message, 'approved recovery plan'
    assert_includes error.message, 'row_ids=[11, 22, 33]'
    assert_equal 4, connection.queries.count { |query| query.include?('LEFT JOIN') }
  end

  def test_preflight_reports_all_orphan_counts_without_changing_schema_or_rows
    connection = ReadOnlyConnection.new(:collection_run_id => 2, :officialized_by_run_id => 1)
    migration = AlignHistoryReferenceTypes.new
    migration.stubs(:connection).returns(connection)
    error = assert_raises(RuntimeError) { migration.preflight! }
    assert_includes error.message, 'project_percent_done_snapshots.collection_run_id'
    assert_includes error.message, 'orphan_count=2'
    assert_includes error.message, 'project_percent_done_snapshots.officialized_by_run_id'
    assert_includes error.message, 'orphan_count=1'
    assert_equal 4, connection.queries.count { |query| query.include?('LEFT JOIN') }
  end

  def test_valid_preflight_returns_whole_plan_using_only_selects
    connection = ReadOnlyConnection.new
    migration = AlignHistoryReferenceTypes.new
    migration.stubs(:connection).returns(connection)
    assert_equal 3, migration.preflight!.size
    assert_equal 4, connection.queries.count { |query| query.include?('LEFT JOIN') }
  end
end
