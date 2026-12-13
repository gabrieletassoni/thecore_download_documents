# frozen_string_literal: true

require 'matrix'
require 'prawn'
require 'prawn/table'
require 'csv'
require 'thecore_download_documents/railtie'
require 'thecore_download_documents/page_rows'

# Helpers that render rows as a PDF table or as a CSV, with the options a controller's send_data takes.
module ThecoreDownloadDocuments
  # DejaVu Sans 2.37, bundled with the gem (licence in fonts/LICENSE): a UTF-8 TrueType font, so a PDF
  # can draw any text the font covers, not only Windows-1252 (#4).
  FONTS_DIR = File.expand_path('thecore_download_documents/fonts', __dir__)
  FONT_FAMILY = {
    normal: File.join(FONTS_DIR, 'DejaVuSans.ttf'),
    bold: File.join(FONTS_DIR, 'DejaVuSans-Bold.ttf')
  }.freeze

  # An A4 landscape PDF: the table (headers first, bold, repeated on every page) and the header and
  # footer texts (:left, :center, :right) on every page.
  def self.pdf_table(header, footer, rows, table_headers, filename)
    pdf = Prawn::Document.new page_layout: :landscape, page_size: 'A4'
    pdf.font_families.update('DejaVuSans' => FONT_FAMILY)
    pdf.font 'DejaVuSans'
    pdf.repeat :all do
      edge_texts(pdf, header, pdf.bounds.top)
      edge_texts(pdf, footer, pdf.bounds.bottom + 18)
    end

    # The table sits between the header and the footer.
    pdf.bounding_box [pdf.bounds.left, pdf.bounds.top - 8], width: pdf.bounds.width, height: pdf.bounds.height - 16 do
      data = cells([table_headers, *rows])
      widths = pdf.make_table(data, header: true) { |table| bold_header(table) }.column_widths
      rows = PageRows.new(pdf, widths).call(data)
      pdf.table(rows, header: true, column_widths: widths) { |table| bold_header(table) }
    end

    [pdf.render, { filename: "#{filename}.pdf", type: 'application/pdf' }]
  end

  # UTF-8 with the byte-order mark, so Excel reads the accents (#8); comma separated.
  BOM = "\uFEFF"
  # A String cell starting with one of these becomes a formula in a spreadsheet (#7).
  FORMULA_START = /\A[=+\-@]/

  # The headers then the rows as CSV; a String cell starting with = + - @ gets a leading ' (OWASP),
  # numbers stay numbers.
  def self.csv_table(rows, table_headers, filename)
    csv = CSV.generate(+BOM) do |out|
      [table_headers, *rows].each do |data|
        out << (data.is_a?(Array) ? data.map { |cell| formula_safe(cell) } : data)
      end
    end

    [csv, { filename: "#{filename}.csv", type: 'text/csv' }]
  end

  def self.formula_safe(cell)
    cell.is_a?(String) && cell.match?(FORMULA_START) ? "'#{cell}" : cell
  end
  private_class_method :formula_safe

  # One line of three texts at +top+; a nil header or footer is empty, keys are indifferent and every
  # value goes through to_s (#6).
  def self.edge_texts(pdf, texts, top)
    texts = (texts || {}).to_h.transform_keys(&:to_s)
    pdf.bounding_box [pdf.bounds.left, top], width: pdf.bounds.width do
      pdf.float { pdf.text texts['left'].to_s, size: 8, align: :left }
      pdf.float { pdf.text texts['center'].to_s, size: 8, align: :center }
      pdf.text texts['right'].to_s, size: 8, align: :right
    end
  end
  private_class_method :edge_texts

  def self.bold_header(table)
    table.row(0).font_style = :bold
    table
  end
  private_class_method :bold_header

  # Every cell as text, so the PDF accepts the rows the CSV does; nil stays an empty cell (#5).
  def self.cells(rows)
    rows.map { |row| row.map(&:to_s) }
  end
  private_class_method :cells
end
