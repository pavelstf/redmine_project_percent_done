require_relative '../../lib/project_percent_done_history_database_safety'

class CreateProjectPercentDoneHistory < ActiveRecord::Migration[6.1]
  def up
    mysql = ProjectPercentDoneHistoryDatabaseSafety.mysql?(connection)
    if mysql
      existing = ProjectPercentDoneHistoryDatabaseSafety::TABLES.select { |table| table_exists?(table) }
      ProjectPercentDoneHistoryDatabaseSafety.require_innodb!(connection, existing + ['projects'])
      ProjectPercentDoneHistoryDatabaseSafety.project_reference_preflight!(connection) if table_exists?(:project_percent_done_snapshots)
    end
    table_options = mysql ? { :options => 'ENGINE=InnoDB' } : {}
    unless table_exists?(:project_percent_done_collection_runs)
      create_table :project_percent_done_collection_runs, **table_options do |t|
        t.string :source, :null => false
        t.string :status, :null => false
        t.string :snapshot_type
        t.date :target_period_end
        t.datetime :started_at, :null => false
        t.datetime :completed_at
        t.integer :projects_processed, :null => false, :default => 0
        t.integer :projects_succeeded, :null => false, :default => 0
        t.integer :projects_failed, :null => false, :default => 0
        t.integer :snapshots_created, :null => false, :default => 0
        t.integer :snapshots_promoted, :null => false, :default => 0
        t.integer :issue_snapshots_created, :null => false, :default => 0
        t.integer :details_deleted, :null => false, :default => 0
        t.integer :projects_recovered, :null => false, :default => 0
        t.text :errors_json
        t.string :email_status, :null => false, :default => 'not_attempted'
        t.integer :email_recipient_count, :null => false, :default => 0
        t.integer :duration_ms
        t.timestamps :null => false
      end
    end

    add_history_index :project_percent_done_collection_runs, :started_at,
              :name => 'idx_ppd_runs_started_at'
    add_history_index :project_percent_done_collection_runs, [:target_period_end, :status],
              :name => 'idx_ppd_runs_period_status'

    unless table_exists?(:project_percent_done_snapshots)
      create_table :project_percent_done_snapshots, **table_options do |t|
        t.integer :project_id, :null => false
        t.bigint :collection_run_id
        t.bigint :officialized_by_run_id
        t.string :snapshot_kind, :null => false
        t.string :period_type, :null => false, :default => 'weekly'
        t.date :period_end
        t.datetime :captured_at, :null => false
        t.string :project_state, :null => false
        t.string :snapshot_source, :null => false, :default => 'direct'
        t.string :timing, :null => false, :default => 'on_time'
        t.integer :deviation_seconds, :null => false, :default => 0
        t.text :project_type_values_json
        t.integer :project_start_custom_field_id
        t.string :project_start_custom_field_name
        t.integer :project_planned_end_custom_field_id
        t.string :project_planned_end_custom_field_name
        t.date :project_start_date
        t.date :project_planned_end_date
        t.string :plan_calendar_mode, :null => false, :default => 'calendar_days_v1'
        t.string :plan_phase
        t.boolean :first_observed_plan, :null => false, :default => false
        t.boolean :start_date_changed, :null => false, :default => false
        t.boolean :planned_end_date_changed, :null => false, :default => false
        t.integer :start_date_change_days
        t.integer :planned_end_date_change_days
        t.integer :planned_duration_days
        t.integer :elapsed_plan_days
        t.decimal :elapsed_plan_percent, :precision => 8, :scale => 4
        t.decimal :schedule_variance_points, :precision => 12, :scale => 6
        t.integer :days_before_start
        t.integer :days_overdue
        t.decimal :spent_hours_total, :precision => 16, :scale => 4
        t.integer :time_entry_count
        t.decimal :hours_before_start, :precision => 16, :scale => 4
        t.decimal :hours_within_plan, :precision => 16, :scale => 4
        t.decimal :hours_after_planned_end, :precision => 16, :scale => 4
        t.decimal :hours_unclassified, :precision => 16, :scale => 4
        t.date :first_time_entry_on
        t.date :last_time_entry_on
        t.boolean :pre_start_activity, :null => false, :default => false
        t.boolean :post_end_activity, :null => false, :default => false
        t.integer :display_percent_done
        t.decimal :raw_percent_done, :precision => 12, :scale => 6
        t.integer :all_project_issue_count
        t.integer :eligible_issue_count
        t.integer :included_issue_count
        t.integer :not_included_issue_count
        t.integer :estimated_issue_count
        t.integer :unestimated_issue_count
        t.integer :estimated_eligible_issue_count
        t.integer :unestimated_eligible_issue_count
        t.integer :excluded_parent_issue_count
        t.integer :ignored_unestimated_issue_count
        t.decimal :known_estimated_hours, :precision => 16, :scale => 4
        t.decimal :total_weight, :precision => 16, :scale => 4
        t.decimal :imputed_weight, :precision => 16, :scale => 4
        t.decimal :estimate_coverage_percent, :precision => 8, :scale => 4
        t.text :warnings_json
        t.text :calculation_settings_json
        t.string :algorithm_version
        t.string :plugin_version
        t.string :rounding_mode
        t.datetime :details_purged_at
        t.timestamps :null => false
      end
    end

    add_history_index :project_percent_done_snapshots, [:project_id, :period_type, :period_end],
              :unique => true, :name => 'idx_ppd_snapshots_project_period'
    add_history_index :project_percent_done_snapshots, [:project_id, :snapshot_kind, :captured_at],
              :name => 'idx_ppd_snapshots_project_kind_time'
    add_history_index :project_percent_done_snapshots, :collection_run_id,
              :name => 'idx_ppd_snapshots_run'
    add_history_foreign_key :project_percent_done_snapshots, :projects,
                    :column => :project_id, :on_delete => :cascade
    add_history_foreign_key :project_percent_done_snapshots,
                    :project_percent_done_collection_runs,
                    :column => :collection_run_id, :on_delete => :nullify,
                    :name => 'fk_ppd_snapshots_capture_run'
    add_history_foreign_key :project_percent_done_snapshots,
                    :project_percent_done_collection_runs,
                    :column => :officialized_by_run_id, :on_delete => :nullify,
                    :name => 'fk_ppd_snapshots_official_run'

    unless table_exists?(:project_percent_done_issue_snapshots)
      create_table :project_percent_done_issue_snapshots, **table_options do |t|
        t.bigint :project_percent_done_snapshot_id, :null => false
        t.integer :issue_id, :null => false
        t.string :subject, :null => false
        t.integer :status_id
        t.string :status_name
        t.decimal :original_done_ratio, :precision => 8, :scale => 4
        t.decimal :effective_done_ratio, :precision => 8, :scale => 4
        t.decimal :estimated_hours, :precision => 16, :scale => 4
        t.decimal :applied_weight, :precision => 16, :scale => 4
        t.decimal :weighted_value, :precision => 16, :scale => 4
        t.boolean :included, :null => false, :default => false
        t.string :exclusion_reason
        t.text :notes_json
        t.timestamps :null => false
      end
    end

    add_history_index :project_percent_done_issue_snapshots,
              [:project_percent_done_snapshot_id, :issue_id],
              :unique => true, :name => 'idx_ppd_issue_snapshots_parent_issue'
    add_history_index :project_percent_done_issue_snapshots, :issue_id,
              :name => 'idx_ppd_issue_snapshots_issue'
    add_history_foreign_key :project_percent_done_issue_snapshots,
                    :project_percent_done_snapshots,
                    :on_delete => :cascade,
                    :name => 'fk_ppd_issue_snapshots_parent'
  end

  def down
    raise ActiveRecord::IrreversibleMigration, 'Retain history; rollback code without dropping tables.'
  end

  private

  def add_history_index(table, columns, **options)
    add_index(table, columns, **options) unless index_exists?(table, columns, :name => options[:name])
  end

  def add_history_foreign_key(table, target, **options)
    column = options[:column] || "#{target.to_s.singularize}_id"
    return if foreign_key_exists?(table, target, :column => column)

    # Recover a partial MySQL migration before adding its missing constraint.
    if connection.adapter_name.match?(/mysql/i) && %w[project_id collection_run_id officialized_by_run_id project_percent_done_snapshot_id].include?(column.to_s)
      reference = connection.columns(table).find { |item| item.name == column.to_s }
      primary = connection.columns(target).find { |item| item.name == 'id' }
      unsigned = primary.sql_type.match?(/unsigned/i)
      if reference.limit != primary.limit || reference.sql_type.match?(/unsigned/i) != unsigned
        raise 'Refusing to narrow a history reference' if reference.limit.to_i > primary.limit.to_i
        change_column table, column, (primary.limit == 8 ? :bigint : :integer), :null => reference.null, :unsigned => unsigned
      end
    end
    add_foreign_key(table, target, **options)
  end
end
