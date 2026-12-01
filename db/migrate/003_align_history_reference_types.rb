require_relative '../../lib/project_percent_done_history_database_safety'

class AlignHistoryReferenceTypes < ActiveRecord::Migration[6.1]
  REFERENCES = [
    [:project_percent_done_snapshots, :collection_run_id, :project_percent_done_collection_runs],
    [:project_percent_done_snapshots, :officialized_by_run_id, :project_percent_done_collection_runs],
    [:project_percent_done_issue_snapshots, :project_percent_done_snapshot_id, :project_percent_done_snapshots]
  ].freeze

  def up
    # Validate every reference before any MySQL DDL (which cannot be rolled back).
    preflight!.each do |table, column, target, reference, primary, unsigned|
      unless reference.limit == primary.limit && reference.sql_type.match?(/unsigned/i) == unsigned
        keys = connection.foreign_keys(table).select { |key| key.column.to_s == column.to_s }
        # DDL is not transactional on MySQL. Restore constraints on failure, too.
        begin
          keys.each { |key| remove_foreign_key table, :name => key.name }
          change_column table, column, (primary.limit == 8 ? :bigint : :integer),
                        :null => reference.null, :unsigned => unsigned
        ensure
          keys.each do |key|
            next if foreign_key_exists?(table, key.to_table, :column => column)

            options = { :column => column, :name => key.name, :primary_key => key.primary_key }
            options[:on_delete] = key.on_delete if key.on_delete
            options[:on_update] = key.on_update if key.on_update
            add_foreign_key table, key.to_table, **options
          end
        end
      end
      unless foreign_key_exists?(table, target, :column => column)
        name = { :collection_run_id => 'fk_ppd_snapshots_capture_run',
                 :officialized_by_run_id => 'fk_ppd_snapshots_official_run',
                 :project_percent_done_snapshot_id => 'fk_ppd_issue_snapshots_parent' }.fetch(column)
        add_foreign_key table, target, :column => column, :name => name,
                        :on_delete => (column == :project_percent_done_snapshot_id ? :cascade : :nullify)
      end
      raise "History foreign key missing after migration: #{table}.#{column}" unless foreign_key_exists?(table, target, :column => column)
    end
  end

  # Read-only; also used by the installer before replacing the installed code.
  def preflight!(require_innodb: true)
    return [] unless connection.adapter_name.match?(/mysql/i)

    ProjectPercentDoneHistoryDatabaseSafety.require_innodb!(connection, REFERENCES.flat_map { |table, _column, target| [table, target] }) if require_innodb
    ProjectPercentDoneHistoryDatabaseSafety.project_reference_preflight!(connection, :require_innodb => require_innodb)
    problems = []
    plans = REFERENCES.map do |table, column, target|
      context = "#{table}.#{column} -> #{target}.id"
      reference = connection.columns(table).find { |item| item.name == column.to_s }
      primary = connection.columns(target).find { |item| item.name == 'id' }
      unless reference && primary
        problems << "#{context}: missing reference or primary-key column"
        next
      end
      unsigned = primary.sql_type.match?(/unsigned/i)
      from = connection.quote_table_name(table)
      to = connection.quote_table_name(target)
      field = connection.quote_column_name(column)
      maximum = unsigned ? (2**(8 * primary.limit) - 1) : (2**(8 * primary.limit - 1) - 1)
      # Disjoint data categories: invalid sign/range is not also reported as orphan.
      orphan_filter = "child.#{field} IS NOT NULL AND parent.id IS NULL AND child.#{field} <= #{maximum}"
      orphan_filter += " AND child.#{field} >= 0" if unsigned
      orphan_source = "#{from} AS child LEFT JOIN #{to} AS parent ON child.#{field} = parent.id WHERE #{orphan_filter}"
      orphan_count = connection.select_value("SELECT COUNT(*) FROM #{orphan_source}").to_i
      if orphan_count.positive?
        examples = connection.select_values("SELECT child.id FROM #{orphan_source} ORDER BY child.id LIMIT 3")
        problems << "#{context}: orphan_count=#{orphan_count}; row_ids=#{examples.inspect}"
      end
      if reference.limit.to_i > primary.limit.to_i
        problems << "#{context}: Refusing to narrow a history reference"
      end
      if unsigned
        negative = connection.select_value("SELECT COUNT(*) FROM #{from} WHERE #{field} < 0").to_i
        if negative.positive?
          examples = connection.select_values("SELECT id FROM #{from} WHERE #{field} < 0 ORDER BY id LIMIT 3")
          problems << "#{context}: Refusing to reinterpret negative history IDs as unsigned; count=#{negative}; row_ids=#{examples.inspect}"
        end
      end
      overflow = connection.select_value("SELECT COUNT(*) FROM #{from} WHERE #{field} > #{maximum}").to_i
      if overflow.positive?
        examples = connection.select_values("SELECT id FROM #{from} WHERE #{field} > #{maximum} ORDER BY id LIMIT 3")
        problems << "#{context}: Refusing history reference overflow; count=#{overflow}; row_ids=#{examples.inspect}"
      end
      [table, column, target, reference, primary, unsigned]
    end
    unless problems.empty?
      raise "History reference preflight failed before DDL:\n#{problems.join("\n")}\nNo schema/data changes were made by this check. Review the references and restore/repair them only through an approved recovery plan; do not delete history or retry blindly."
    end
    plans
  end

  def down
    raise ActiveRecord::IrreversibleMigration, 'Keep widened references and history; rollback plugin code only.'
  end
end
