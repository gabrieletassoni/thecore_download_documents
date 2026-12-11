# frozen_string_literal: true

require 'test_helper'

# ThecoreDownloadDocuments.pdf_table: an A4 landscape PDF with the table (headers first) and the
# given header and footer texts on every page, plus the options a controller's send_data takes.
class PdfTableTest < ActiveSupport::TestCase
  # The texts Prawn drew, one per TJ operator (its kerning splits a text into hex pieces).
  def drawn_texts(pdf)
    pdf.scan(/\[(.*?)\] TJ/).map { |(pieces)| pieces.scan(/<(\h*)>/).join.then { |hex| [hex].pack('H*') } }
  end

  def render(rows, pages: 1)
    rows *= pages if pages > 1
    ThecoreDownloadDocuments.pdf_table({ left: 'IMAS', center: 'Worked hours', right: 'December' },
                                       { left: 'Printed by admin', right: 'mytask' },
                                       rows, %w[Name Hours], 'hours')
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
    pdf, = render([['Rossi', 8]], pages: 60)

    pages = pdf.scan(%r{/Type /Page\b}).size
    assert_operator pages, :>, 1
    assert_equal 1, drawn_texts(pdf).count('Worked hours')
    assert_equal 1, drawn_texts(pdf).count('Printed by admin')
    assert_equal pages, pdf.scan(%r{/Stamp1 Do}).size
  end

  test 'DLD-001 leaves the caller\'s rows as they were, the headers still first and bold' do
    rows = [['Rossi', 8]]

    pdf, = render(rows)

    assert_equal [['Rossi', 8]], rows
    assert_equal %w[Name Hours Rossi 8], drawn_texts(pdf).first(4)
    assert_includes pdf, '/BaseFont /Helvetica-Bold'
  end
end
