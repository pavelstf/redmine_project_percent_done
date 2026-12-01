require_relative '../../lib/project_percent_done_history_database_safety'

class AddHistoryProjectCascade < ActiveRecord::Migration[6.1]
  def preflight!
    ProjectPercentDoneHistoryDatabaseSafety.project_reference_preflight!(connection)
  end

  def up
    preflight!
    return if foreign_key_exists?(:project_percent_done_snapshots, :projects, :column => :project_id)
    if ProjectPercentDoneHistoryDatabaseSafety.mysql?(connection)
      reference = connection.columns(:project_percent_done_snapshots).find { |column| column.name == 'project_id' }
      primary = connection.columns(:projects).find { |column| column.name == 'id' }
      unsigned = primary.sql_type.match?(/unsigned/i)
      if reference.limit != primary.limit || reference.sql_type.match?(/unsigned/i) != unsigned
        change_column :project_percent_done_snapshots, :project_id, (primary.limit == 8 ? :bigint : :integer), :null => reference.null, :unsigned => unsigned
      end
    end
    add_foreign_key :project_percent_done_snapshots, :projects, :column => :project_id, :on_delete => :cascade, :name => 'fk_ppd_snapshots_project'
    raise 'Project cascade missing after migration' unless preflight![:cascade]
  end

  def down
    raise ActiveRecord::IrreversibleMigration, 'Keep project cascade and history; rollback code only.'
  end
end
