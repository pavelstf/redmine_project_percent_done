require File.expand_path('../../test_helper', __dir__)
require Rails.root.join('plugins/redmine_project_percent_done/lib/project_percent_done_history_database_safety')

class HistoryDatabaseSafetyTest < ActiveSupport::TestCase
  def connection(engines)
    mock.tap do |db|
      db.stubs(:adapter_name).returns('Mysql2')
      db.stubs(:select_value).returns('DEFAULT')
      db.stubs(:select_rows).returns(engines.to_a)
    end
  end

  def test_myisam_and_unknown_engines_refuse_before_ddl
    db = connection('a' => 'MyISAM', 'b' => nil)
    error = assert_raises(RuntimeError) { ProjectPercentDoneHistoryDatabaseSafety.require_innodb!(db, %w[a b missing]) }
    assert_includes error.message, 'a: engine=MyISAM'
    assert_includes error.message, 'b: engine=unknown/missing'
    assert_includes error.message, 'missing: engine=unknown/missing'
    assert_includes error.message, 'before DDL'
  end

  def test_innodb_passes
    assert_nil ProjectPercentDoneHistoryDatabaseSafety.require_innodb!(connection('a' => 'InnoDB'), ['a'])
  end

  def test_full_database_backup_refuses_unrelated_myisam
    error = assert_raises(RuntimeError) do
      ProjectPercentDoneHistoryDatabaseSafety.backup_options!(connection('history' => 'InnoDB', 'other_plugin' => 'MyISAM'), :mode => 'transactional')
    end
    assert_includes error.message, 'other_plugin=MyISAM'
  end

  def test_locked_backup_requires_explicit_writer_acknowledgement
    assert_raises(RuntimeError) do
      ProjectPercentDoneHistoryDatabaseSafety.backup_options!(connection('a' => 'MyISAM'), :mode => 'locked', :writers_stopped => nil)
    end
    options = ProjectPercentDoneHistoryDatabaseSafety.backup_options!(connection('a' => 'MyISAM'), :mode => 'locked', :writers_stopped => 'YES')
    assert_equal ['--skip-single-transaction', '--lock-tables'], options
  end

  def test_unknown_or_empty_backup_inventory_is_refused
    [ {}, { 'a' => nil }, { 'a' => 'MEMORY' } ].each do |inventory|
      assert_raises(RuntimeError) do
        ProjectPercentDoneHistoryDatabaseSafety.backup_options!(connection(inventory), :mode => 'locked', :writers_stopped => 'YES')
      end
    end
    assert_raises(RuntimeError) do
      ProjectPercentDoneHistoryDatabaseSafety.backup_options!(connection('a' => 'InnoDB'), :mode => 'typo')
    end
  end
end
