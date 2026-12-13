# frozen_string_literal: true

require 'test_helper'
require 'pdf-reader'

# ThecoreDownloadDocuments.pdf_table: an A4 landscape PDF with the table (headers first) and the
# given header and footer texts on every page, plus the options a controller's send_data takes.
class PdfTableTest < ActiveSupport::TestCase
  HEADER = { left: 'IMAS', center: 'Worked hours', right: 'December' }.freeze
  FOOTER = { left: 'Printed by admin', right: 'mytask' }.freeze

  # The texts drawn on a page, in drawing order (the table, then the header and footer stamp):
  # pdf-reader decodes the embedded fonts glyph by glyph; glyphs on one line closer than a cell's
  # padding are one text, a gap wider than a hairline being a space.
  def drawn_texts(pdf, page: 1)
    glyphs = PDF::Reader.new(StringIO.new(pdf)).page(page).runs(merge: false, skip_zero_width: true)
    glyphs.slice_when { |a, b| a.y != b.y || (b.x - a.endx).abs > 4 }.map do |text|
      text.each_cons(2).map { |a, b| b.x - a.endx > 0.5 ? "#{a.text} " : a.text }.join + text.last.text
    end
  end

  def page_count(pdf)
    PDF::Reader.new(StringIO.new(pdf)).page_count
  end

  def fonts(pdf)
    pdf.scan(%r{/BaseFont /(?:\h{6}\+)?([\w-]+)}).flatten.uniq.sort
  end

  def render(rows, header: HEADER, footer: FOOTER, table_headers: %w[Name Hours], filename: 'hours')
    ThecoreDownloadDocuments.pdf_table(header, footer, rows, table_headers, filename)
  end

  test 'draws the table headers, the rows, the header and the footer' do
    pdf, options = render([['Rossi', 8], ['Bianchi', 4.5]])

    assert pdf.start_with?('%PDF-')
    assert_equal({ filename: 'hours.pdf', type: 'application/pdf' }, options)
    assert_equal ['Name', 'Hours', 'Rossi', '8', 'Bianchi', '4.5',
                  'IMAS', 'Worked hours', 'December', 'Printed by admin', 'mytask'], drawn_texts(pdf)
  end

  test 'is an A4 landscape page' do
    pdf, = render([['Rossi', 8]])

    assert_includes pdf, '/MediaBox [0 0 841.89 595.28]'
  end

  # Prawn draws a repeated block once, as a stamp (a form XObject) that every page paints.
  test 'repeats the header and the footer on every page' do
    pdf, = render([['Rossi', 8]] * 60)

    pages = page_count(pdf)
    assert_operator pages, :>, 1
    assert_includes drawn_texts(pdf, page: pages), 'Worked hours'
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
end
