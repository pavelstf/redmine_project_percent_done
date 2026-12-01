# Standalone: also loaded from the extracted candidate before code replacement.
module ProjectPercentDoneHistoryDatabaseSafety
  TABLES = %w[project_percent_done_collection_runs project_percent_done_snapshots project_percent_done_issue_snapshots].freeze

  def self.mysql?(connection)
    connection.adapter_name.match?(/mysql/i)
  end

  def self.engines(connection)
    connection.select_rows("SELECT TABLE_NAME, ENGINE FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE'").to_h
  end

  def self.require_innodb_available!(connection)
    support = connection.select_value("SELECT SUPPORT FROM information_schema.ENGINES WHERE ENGINE = 'InnoDB'")
    raise 'InnoDB unavailable; refusing before DDL' unless %w[YES DEFAULT].include?(support.to_s.upcase)
  end

  def self.require_innodb!(connection, tables)
    return unless mysql?(connection)
    require_innodb_available!(connection)
    inventory = engines(connection)
    problems = tables.map(&:to_s).uniq.filter_map do |table|
      engine = inventory[table]
      "#{table}: engine=#{engine || 'unknown/missing'}; InnoDB required" unless engine.to_s.casecmp('InnoDB').zero?
    end
    return if problems.empty?
    raise "History engine preflight failed before DDL:\n#{problems.join("\n")}\nNo schema/data changes were made by this check. Use the separately approved legacy InnoDB preparation procedure; do not retry blindly."
  end

  def self.backup_options!(connection, mode: ENV.fetch('PPD_BACKUP_MODE', 'transactional'), writers_stopped: ENV['PPD_WRITERS_STOPPED'])
    raise 'Backup supports MySQL/MariaDB only' unless mysql?(connection)
    inventory = engines(connection)
    raise 'Cannot establish backup engine inventory' if inventory.empty?
    bad = inventory.reject { |_table, engine| engine.to_s.casecmp('InnoDB').zero? }
    case mode
    when 'transactional'
      unless bad.empty?
        raise "Backup preflight refused before code replacement: non-InnoDB tables #{bad.map { |t,e| "#{t}=#{e || 'unknown'}" }.join(', ')}. Use locked mode only after stopping ALL database writers."
      end
      ['--single-transaction', '--skip-lock-tables']
    when 'locked'
      raise 'Locked backup requires PPD_WRITERS_STOPPED=YES (web, cron, workers, external writers)' unless writers_stopped == 'YES'
      unknown = bad.reject { |_table, engine| engine.to_s.casecmp('MyISAM').zero? }
      raise "Unsupported backup engines: #{unknown.inspect}" unless unknown.empty?
      # Scoped to this database; no global locks on a shared hosting server.
      ['--skip-single-transaction', '--lock-tables']
    else
      raise "Unknown PPD_BACKUP_MODE=#{mode}"
    end
  end

  def self.project_reference_report(connection)
    from = connection.quote_table_name('project_percent_done_snapshots')
    missing = "#{from} AS child LEFT JOIN projects AS parent ON parent.id=child.project_id WHERE parent.id IS NULL"
    keys = connection.foreign_keys('project_percent_done_snapshots').select { |key| key.column.to_s == 'project_id' }
    { :engines => (mysql?(connection) ? engines(connection).slice('projects', 'project_percent_done_snapshots') : {}),
      :orphan_count => connection.select_value("SELECT COUNT(*) FROM #{missing}").to_i,
      :row_ids => connection.select_values("SELECT child.id FROM #{missing} ORDER BY child.id LIMIT 3"),
      :cascade => keys.any? { |key| key.to_table.to_s == 'projects' && key.on_delete.to_s == 'cascade' && (key.primary_key || 'id').to_s == 'id' } }
  end

  def self.project_reference_preflight!(connection, require_innodb: true)
    report = project_reference_report(connection)
    raise "Project reference preflight failed before DDL: orphan_count=#{report[:orphan_count]}; row_ids=#{report[:row_ids].inspect}. No history deleted; approved recovery required." if report[:orphan_count].positive?
    if mysql?(connection)
      require_innodb!(connection, %w[project_percent_done_snapshots projects]) if require_innodb
      reference = connection.columns('project_percent_done_snapshots').find { |column| column.name == 'project_id' }
      primary = connection.columns('projects').find { |column| column.name == 'id' }
      raise 'Missing project reference/primary column' unless reference && primary
      raise 'Refusing to narrow project reference before DDL' if reference.limit.to_i > primary.limit.to_i
      maximum = primary.sql_type.match?(/unsigned/i) ? 2**(8*primary.limit)-1 : 2**(8*primary.limit-1)-1
      raise 'Project reference range invalid before DDL' if connection.select_value("SELECT COUNT(*) FROM #{connection.quote_table_name('project_percent_done_snapshots')} WHERE project_id > #{maximum}#{primary.sql_type.match?(/unsigned/i) ? ' OR project_id < 0' : ''}").to_i.positive?
    end
    keys = connection.foreign_keys('project_percent_done_snapshots').select { |key| key.column.to_s == 'project_id' }
    raise 'Unexpected project foreign key; review before DDL' if keys.any? { |key| key.to_table.to_s != 'projects' || key.on_delete.to_s != 'cascade' || (key.primary_key || 'id').to_s != 'id' }
    report
  end

  # A final .sql filename is published only after a successful, nonempty dump.
  def self.write_backup!(backup, command, environment)
    partial = backup + '.partial'
    raise "Backup destination exists: #{backup}" if [backup, partial, backup+'.failed'].any? { |path| File.exist?(path) }
    begin
      File.open(partial, File::WRONLY | File::CREAT | File::EXCL, 0600) do |file|
        pid = Process.spawn(environment, *command, :out => file)
        _, status = Process.wait2(pid)
        raise 'Dump failed or empty' unless status.success? && file.size.positive?
        file.flush
        file.fsync
      end
      File.rename(partial, backup)
    rescue StandardError, Interrupt => error
      File.rename(partial, backup+'.failed') if File.exist?(partial)
      raise "Backup failed; no conversion/replacement started; failed artifact=#{backup}.failed: #{error.message}"
    end
  end

  # Logical content comparison; physical CHECKSUM TABLE changes across engines.
  def self.fingerprint(connection, table)
    require 'digest'
    require 'json'
    digest = Digest::SHA256.new
    last_id = nil
    count = 0
    loop do
      filter = last_id.nil? ? '' : " WHERE id > #{Integer(last_id)}"
      rows = connection.select_rows("SELECT * FROM #{connection.quote_table_name(table)}#{filter} ORDER BY id LIMIT 2000")
      break if rows.empty?
      id_index = connection.columns(table).index { |column| column.name == 'id' }
      rows.each { |row| digest.update(JSON.generate(row)); count += 1 }
      last_id = rows.last.fetch(id_index)
    end
    { :rows => count, :sha256 => digest.hexdigest }
  end

  def self.shape(connection, table)
    [connection.columns(table).map { |column| [column.name, column.sql_type, column.null, column.default] },
     connection.indexes(table).map { |index| [index.name, index.unique, index.columns, index.lengths] }.sort_by(&:first),
     connection.primary_key(table),
     connection.select_rows("SELECT TABLE_COLLATION, AUTO_INCREMENT FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME=#{connection.quote(table.to_s)}")]
  end

  # Called only by the separate preparation tool, never by a migration/installer.
  def self.convert_history!(connection)
    require_innodb_available!(connection)
    inventory = engines(connection)
    TABLES.each do |table|
      raise "Unsupported preparation engine #{table}=#{inventory[table]}" unless %w[InnoDB MyISAM].include?(inventory[table])
    end
    shapes = TABLES.to_h { |table| [table, shape(connection, table)] }
    before = TABLES.to_h { |table| [table, fingerprint(connection, table)] }
    TABLES.each do |table|
      next if inventory[table] == 'InnoDB'
      connection.execute("ALTER TABLE #{connection.quote_table_name(table)} ENGINE=InnoDB")
      require_innodb!(connection, [table])
      raise "Column/index mismatch after converting #{table}" unless shape(connection, table) == shapes.fetch(table)
      raise "Content mismatch after converting #{table}; stop and use recovery plan" unless fingerprint(connection, table) == before.fetch(table)
      yield table if block_given?
    end
    raise 'History content changed during preparation' unless TABLES.all? { |table| fingerprint(connection, table) == before.fetch(table) }
    before
  end
end
