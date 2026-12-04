# frozen_string_literal: true

require "fileutils"

    # Option B: Alternatively, fetch all public tables excluding Rails internal tables:
    # excluded = %w[schema_migrations ar_internal_metadata]
    # tables = ActiveRecord::Base.connection.tables.reject { |name| excluded.include?(name) }.sort
  file_path = ARGV[0]

  conn = ActiveRecord::Base.connection
  raw_conn = conn.raw_connection


  CSV.foreach(file_path, col_sep: "\t", headers: true, header_converters: :symbol) do |row|

    table_name = "lime_survey_#{row[:survey_id]}"
    prefix, cohort, fom, block = row[:survey_title].split(":")
    output_file = "#{cohort}_fom_#{block}.txt"

    unless conn.table_exists?(table_name)
      warn "[SKIP] Table does not exist: #{table_name}"
      next
    end

    quoted_table = conn.quote_table_name(table_name)
    columns = conn.columns(table_name).map(&:name)
    header_line = "#{columns.join("\t")}\n"

    file_path = "script/#{output_file}"

    puts "Exporting #{table_name} -> #{file_path}..."

    File.open(file_path, "wb:UTF-8") do |file|
      file.write(header_line)

      # Standard PostgreSQL COPY TO STDOUT defaults to tab-delimited text format,
      # escaping tabs, newlines, and backslashes cleanly.
      sql = "COPY #{quoted_table} TO STDOUT WITH (FORMAT text, DELIMITER E'\\t', NULL '')"

      raw_conn.copy_data(sql) do
        while (row = raw_conn.get_copy_data)
          file.write(row)
        end
      end
    end
    puts "Exporting #{table_name} -> #{file_path}..."

  end
