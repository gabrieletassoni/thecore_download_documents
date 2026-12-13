# frozen_string_literal: true

require 'test_helper'

# ThecoreDownloadDocuments.csv_table: rows (with their headers first) as CSV, plus the options a
# controller's send_data takes.
class CsvTableTest < ActiveSupport::TestCase
  BOM = "\uFEFF"

  def csv(rows, headers = %w[A B], filename = 'x')
    ThecoreDownloadDocuments.csv_table(rows, headers, filename)
  end

  test 'DLD-002 leaves the caller\'s rows as they were' do
    rows = [['Rossi', 8]]

    text, = csv(rows, %w[Name Hours], 'hours')

    assert_equal [['Rossi', 8]], rows
    assert_equal "#{BOM}Name,Hours\nRossi,8\n", text
  end

  test 'DLD-012 headers then rows, quoted where needed' do
    text, options = csv([['Rossi, Mario', 8], ['Bianchi', 4.5], ['a"b', "c\nd"]], %w[Name Hours], 'hours')

    assert_equal "#{BOM}Name,Hours\n\"Rossi, Mario\",8\nBianchi,4.5\n\"a\"\"b\",\"c\nd\"\n", text
    assert_equal({ filename: 'hours.csv', type: 'text/csv' }, options)
  end

  test 'DLD-013 missing parts' do
    assert_equal "#{BOM}A,B\n", csv(nil).first
    assert_equal "#{BOM}\n", csv([], []).first
    assert_equal "#{BOM}A,B\na,\n", csv([['a', nil]]).first
    assert_equal "#{BOM}A,B\na\nb,2,3\n", csv([['a'], ['b', 2, 3]]).first
  end

  # DLD-014 (#7): a typed value must never become a formula in a spreadsheet.
  test 'DLD-014 string cells starting with = + - @ get a leading quote, numbers stay numbers' do
    text, = csv([['=1+2', '+SUM(A1)', '-3', '@cmd', '=HYPERLINK("http://x")', -3, 4.5, 'a=b']], %w[=H B])

    assert_equal "#{BOM}'=H,B\n'=1+2,'+SUM(A1),'-3,'@cmd,\"'=HYPERLINK(\"\"http://x\"\")\",-3,4.5,a=b\n", text
  end

  test 'DLD-015 any cell is written with to_s' do
    row = [:sym, Date.new(2026, 12, 13), Time.utc(2026, 12, 13, 10), BigDecimal('4.50'), 4.5, true, %w[x y]]

    assert_equal "#{BOM}A,B\nsym,2026-12-13,2026-12-13 10:00:00 UTC,4.5,4.5,true,\"[\"\"x\"\", \"\"y\"\"]\"\n",
                 csv([row]).first
    assert_raises(NoMethodError) { csv([{ a: 1 }]) }
  end

  # DLD-016 (#8): Excel reads the accents only with the byte-order mark.
  test 'DLD-016 UTF-8 with the byte-order mark, comma separated' do
    text, = csv([%w[Città €]])

    assert_equal "#{BOM}A,B\nCittà,€\n", text
    assert_equal Encoding::UTF_8, text.encoding
    assert_equal [0xEF, 0xBB, 0xBF], text.bytes.first(3)
    assert_equal Encoding::UTF_8, csv([%w[a b]]).first.encoding
  end

  test 'DLD-017 the filename is used as given' do
    assert_equal({ filename: '../../etc/passwd.csv', type: 'text/csv' }, csv([], %w[A], '../../etc/passwd').last)
  end
end
