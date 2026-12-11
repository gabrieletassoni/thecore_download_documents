# frozen_string_literal: true

require 'test_helper'

# ThecoreDownloadDocuments.csv_table: rows (with their headers first) as CSV, plus the options a
# controller's send_data takes.
class CsvTableTest < ActiveSupport::TestCase
  test 'renders the headers then the rows, quoting fields that need it' do
    csv, options = ThecoreDownloadDocuments.csv_table([['Rossi, Mario', 8], ['Bianchi', 4.5]], %w[Name Hours], 'hours')

    assert_equal "Name,Hours\n\"Rossi, Mario\",8\nBianchi,4.5\n", csv
    assert_equal({ filename: 'hours.csv', type: 'text/csv' }, options)
  end

  test 'DLD-002 leaves the caller\'s rows as they were' do
    rows = [['Rossi', 8]]

    csv, = ThecoreDownloadDocuments.csv_table(rows, %w[Name Hours], 'hours')

    assert_equal [['Rossi', 8]], rows
    assert_equal "Name,Hours\nRossi,8\n", csv
  end
end
