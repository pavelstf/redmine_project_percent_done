require File.expand_path('../../test_helper', __dir__)
require Rails.root.join('plugins/redmine_project_percent_done/db/migrate/004_add_history_project_cascade')
require 'tmpdir'
require 'rbconfig'

class HistoryProjectCascadeTest < ActiveSupport::TestCase
  include ProjectPercentDoneTestSupport

  def test_project_destroy_removes_snapshots_and_details_after_repeat_migration
    snapshot = ProjectPercentDoneSnapshot.create!(:project => test_project, :snapshot_kind => 'operational',
      :period_type => 'weekly', :captured_at => Time.current, :period_end => Date.current, :project_state => 'active')
    detail = ProjectPercentDoneIssueSnapshot.create!(:snapshot => snapshot, :issue_id => 900001, :subject => 'Synthetic deletion evidence')
    2.times { AddHistoryProjectCascade.new.up }
    assert ProjectPercentDoneHistoryDatabaseSafety.project_reference_report(ActiveRecord::Base.connection)[:cascade]
    test_project.destroy!
    refute ProjectPercentDoneSnapshot.exists?(snapshot.id)
    refute ProjectPercentDoneIssueSnapshot.exists?(detail.id)
  end

  def test_orphan_preflight_refuses_without_ddl_or_deletion
    db = mock
    db.stubs(:adapter_name).returns('SQLite')
    db.stubs(:foreign_keys).returns([])
    db.stubs(:quote_table_name).returns('project_percent_done_snapshots')
    db.stubs(:select_value).returns(1)
    db.stubs(:select_values).returns([123])
    db.expects(:execute).never
    migration = AddHistoryProjectCascade.new
    migration.stubs(:connection).returns(db)
    migration.expects(:add_foreign_key).never
    error = assert_raises(RuntimeError) { migration.up }
    assert_includes error.message, 'orphan_count=1'
    assert_includes error.message, 'row_ids=[123]'
    assert_includes error.message, 'No history deleted'
  end

  def test_core_myisam_refuses_before_project_ddl
    db = mock
    db.stubs(:adapter_name).returns('Mysql2')
    db.stubs(:select_value).returns('DEFAULT')
    db.stubs(:select_rows).returns([['projects','MyISAM'],['project_percent_done_snapshots','InnoDB']])
    ProjectPercentDoneHistoryDatabaseSafety.stubs(:project_reference_report).returns(:orphan_count => 0)
    migration = AddHistoryProjectCascade.new
    migration.stubs(:connection).returns(db)
    migration.expects(:change_column).never
    migration.expects(:add_foreign_key).never
    error = assert_raises(RuntimeError) { migration.up }
    assert_includes error.message, 'projects: engine=MyISAM'
  end
end

class HistoryBackupPublicationTest < ActiveSupport::TestCase
  def with_backup
    Dir.mktmpdir('ppd-qa8-backup-') { |dir| yield File.join(dir,'backup.sql') }
  end

  def test_success_publishes_final_only
    with_backup do |path|
      ProjectPercentDoneHistoryDatabaseSafety.write_backup!(path,[RbConfig.ruby,'-e',"STDOUT.write('verified dump')"],{})
      assert_equal 'verified dump', File.read(path)
      refute File.exist?(path+'.partial')
      refute File.exist?(path+'.failed')
    end
  end

  def test_failed_child_publishes_failed_only
    with_backup do |path|
      error=assert_raises(RuntimeError) { ProjectPercentDoneHistoryDatabaseSafety.write_backup!(path,[RbConfig.ruby,'-e',"STDOUT.write('header'); exit 1"],{}) }
      refute File.exist?(path)
      refute File.exist?(path+'.partial')
      assert_equal 'header',File.read(path+'.failed')
      assert_includes error.message,'.sql.failed'
    end
  end

  def test_spawn_failure_is_not_a_valid_backup
    with_backup do |path|
      assert_raises(RuntimeError) { ProjectPercentDoneHistoryDatabaseSafety.write_backup!(path,[path+'.missing-command'],{}) }
      refute File.exist?(path)
      assert File.exist?(path+'.failed')
    end
  end

  def test_existing_backup_is_never_overwritten
    with_backup do |path|
      File.write(path,'keep')
      assert_raises(RuntimeError) { ProjectPercentDoneHistoryDatabaseSafety.write_backup!(path,[],{}) }
      assert_equal 'keep',File.read(path)
      refute File.exist?(path+'.partial')
    end
  end
end
