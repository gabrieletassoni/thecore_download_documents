# frozen_string_literal: true

require 'test_helper'
require_relative 'support/pdf_reading'

# ThecoreDownloadDocuments.pdf_table: an A4 landscape PDF with the table (headers first) and the
# given header and footer texts on every page, plus the options a controller's send_data takes.
class PdfTableTest < ActiveSupport::TestCase
  HEADER = { left: 'IMAS', center: 'Worked hours', right: 'December' }.freeze
  FOOTER = { left: 'Printed by admin', right: 'mytask' }.freeze

  include PdfReading

  def render(rows, header: HEADER, footer: FOOTER, table_headers: %w[Name Hours], filename: 'hours')
    ThecoreDownloadDocuments.pdf_table(header, footer, rows, table_headers, filename)
  end

  test 'DLD-003 draws the table headers, the rows, the header and the footer' do
    pdf, options = render([['Rossi', 8], ['Bianchi', 4.5]])

    assert pdf.start_with?('%PDF-')
    assert_equal({ filename: 'hours.pdf', type: 'application/pdf' }, options)
    assert_equal ['Name', 'Hours', 'Rossi', '8', 'Bianchi', '4.5',
                  'IMAS', 'Worked hours', 'December', 'Printed by admin', 'mytask'], drawn_texts(pdf)
  end

  test 'DLD-003 is an A4 landscape page' do
    pdf, = render([['Rossi', 8]])

    assert_includes pdf, '/MediaBox [0 0 841.89 595.28]'
  end

  # Prawn draws a repeated block once, as a stamp (a form XObject) that every page paints.
  test 'DLD-004 repeats the header and the footer on every page, the table headers too' do
    pdf, = render([['Rossi', 8]] * 60)

    pages = page_count(pdf)
    assert_operator pages, :>, 1
    assert_includes drawn_texts(pdf, page: pages), 'Worked hours'
    assert_equal %w[Name Hours], drawn_texts(pdf, page: pages).first(2)
    assert_equal pages, pdf.scan(%r{/Stamp1 Do}).size
  end

  test 'DLD-001 leaves the caller\'s rows as they were, the headers still first and bold' do
    rows = [['Rossi', 8]]

    pdf, = render(rows, header: {}, footer: {})

    assert_equal [['Rossi', 8]], rows
    assert_equal %w[Name Hours Rossi 8], drawn_texts(pdf)
    assert_includes fonts(pdf), 'DejaVuSans-Bold'
  end

  # DLD-008 (#4): the bundled DejaVu Sans draws text Helvetica's Windows-1252 cannot.
  test 'DLD-008 draws UTF-8 text in cells, header and footer with the bundled DejaVu Sans' do
    pdf, = render([['Łódź', 'Привет'], ['Città perché €', '✓ ok']],
                  header: { left: '✓ header' }, footer: { right: 'Ελληνικά' })

    assert_equal ['Name', 'Hours', 'Łódź', 'Привет', 'Città perché €', '✓ ok', '✓ header', 'Ελληνικά'],
                 drawn_texts(pdf)
    assert_equal %w[DejaVuSans DejaVuSans-Bold], fonts(pdf)
  end

  # DLD-007 (#5): both helpers accept the same rows.
  test 'DLD-007 converts every cell with to_s, nil staying an empty cell' do
    rows = [[:sym, Date.new(2026, 12, 13)], [Time.utc(2026, 12, 13, 10), BigDecimal('4.50')], [{ a: 1 }, nil]]

    pdf, = render(rows, header: {}, footer: {}, table_headers: [:name, 2])

    assert_equal ['name', '2', 'sym', '2026-12-13', '2026-12-13 10:00:00 UTC', '4.5', { a: 1 }.to_s], drawn_texts(pdf)
  end

  # DLD-006 (#6): a nil header or footer is {}, keys are indifferent, values go through to_s.
  test 'DLD-006 header and footer: nil is empty, string keys are read, values converted with to_s' do
    pdf, = render([['a', 1]], header: nil, footer: nil)
    assert_equal %w[Name Hours a 1], drawn_texts(pdf)

    pdf, = render([['a', 1]], header: { 'left' => 'SL', center: 8 }, footer: { 'right' => :done })
    assert_equal %w[Name Hours a 1 SL 8 done], drawn_texts(pdf)
  end

  test 'DLD-005 missing parts are blank, not errors' do
    [[], nil].each do |rows|
      pdf, = render(rows)
      assert_equal ['Name', 'Hours', 'IMAS', 'Worked hours', 'December', 'Printed by admin', 'mytask'],
                   drawn_texts(pdf)
    end

    pdf, = render([['a'], ['b', 2, 3], ['c', nil]], header: {}, footer: {}, table_headers: %w[A B])
    assert_equal %w[A B a b 2 3 c], drawn_texts(pdf)

    assert_raises(NoMethodError) { render([], table_headers: []) }
  end

  test 'DLD-009 a table wider than the page raises CannotFit' do
    error = assert_raises(Prawn::Errors::CannotFit) { render([['abcdefghij'] * 40], table_headers: ['h'] * 40) }
    assert_match(/requested 769.89/, error.message)
    render([['abcdefghij'] * 37], table_headers: ['h'] * 37)
  end

  test 'DLD-009 a cell taller than a page continues on the next pages, no text lost' do
    lines = Array.new(200) { |i| "line #{i}" }
    pdf, = render([['before', 0], [lines.join("\n"), 1], ['after', 2]], header: {}, footer: {}, table_headers: %w[A B])
    texts = (1..page_count(pdf)).flat_map { |page| drawn_texts(pdf, page: page) }

    assert_operator page_count(pdf), :>, 2
    assert_equal lines, texts.grep(/\Aline \d+\z/)
    assert_equal %w[before 0 1 after 2], texts - lines - %w[A B]
    assert_equal page_count(pdf), texts.count('A')

    pdf, = render([['x' * 5000, 1]], header: {}, footer: {})
    texts = (1..page_count(pdf)).flat_map { |page| drawn_texts(pdf, page: page) }
    assert_equal 5000, texts.join.count('x')
  end

  test 'DLD-009 a cell that cannot fit a page raises naming its row and column' do
    tall = Array.new(34) { |i| "h#{i}" }.join("\n")
    error = assert_raises(ArgumentError) { render([['', "b\nb\nb\nb"]], table_headers: ['Name', tall]) }
    assert_match(/row 1, column 2 \(h0/, error.message)

    taller = Array.new(60) { |i| "h#{i}" }.join("\n")
    error = assert_raises(ArgumentError) { render([['a', 1]], table_headers: ['Name', taller]) }
    assert_match(/table headers, column 2 \(h0/, error.message)
  end

  test 'DLD-010 cell text is drawn literally' do
    pdf, = render([['<b>x</b>', 1]], header: {}, footer: {})

    assert_includes drawn_texts(pdf), '<b>x</b>'
  end

  test 'DLD-011 the filename is used as given' do
    assert_equal({ filename: '../../etc/passwd.pdf', type: 'application/pdf' },
                 render([], filename: '../../etc/passwd').last)
    assert_equal({ filename: '.pdf', type: 'application/pdf' }, render([], filename: nil).last)
  end
end
