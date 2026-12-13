require 'matrix'
require "prawn"
require "prawn/table"
require 'csv'
require "thecore_download_documents/railtie"

module ThecoreDownloadDocuments
  # DejaVu Sans 2.37, bundled with the gem (licence in fonts/LICENSE): a UTF-8 TrueType font, so a PDF
  # can draw any text the font covers, not only Windows-1252 (#4).
  FONTS_DIR = File.expand_path("thecore_download_documents/fonts", __dir__)
  FONT_FAMILY = {
    normal: File.join(FONTS_DIR, "DejaVuSans.ttf"),
    bold: File.join(FONTS_DIR, "DejaVuSans-Bold.ttf")
  }.freeze

  def self.pdf_table header, footer, rows, table_headers, filename
    pdf = Prawn::Document.new page_layout: :landscape, page_size: "A4"
    pdf.font_families.update("DejaVuSans" => FONT_FAMILY)
    pdf.font "DejaVuSans"
    pdf.repeat :all do
      # Header
      pdf.bounding_box [pdf.bounds.left, pdf.bounds.top], width: pdf.bounds.width do
        pdf.float do
          pdf.text (header[:left] || ""), size: 8, align: :left
        end
        pdf.float do
          pdf.text (header[:center] || ""), size: 8, align: :center
        end
        pdf.text (header[:right] || ""), size: 8, align: :right
      end
      # Footer
      pdf.bounding_box [pdf.bounds.left, pdf.bounds.bottom + 18], width: pdf.bounds.width do
        pdf.float do
          pdf.text (footer[:left] || ""), size: 8, align: :left
        end
        pdf.float do
          pdf.text (footer[:center] || ""), size: 8, align: :center
        end
        pdf.text (footer[:right] || ""), size: 8, align: :right
      end
    end
    
    # Create another box that is placed on the page after our footer is
    pdf.bounding_box [pdf.bounds.left, pdf.bounds.top-8], width: pdf.bounds.width, height: pdf.bounds.height - 16 do
      #Generate the rest of your PDF content here
      pdf.table [table_headers, *rows], header: true do |table| table.row(0).font_style = :bold end
    end

    return pdf.render, {filename: "#{filename}.pdf", type: "application/pdf"}
  end

  def self.csv_table rows, table_headers, filename
    csv = CSV.generate do |row|
      [table_headers, *rows].each do |data|
        row << data
      end
    end

    return csv, {filename: "#{filename}.csv", type: "text/csv"}
  end
end
