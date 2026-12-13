# frozen_string_literal: true

require 'pdf-reader'

# Reads back a rendered PDF with pdf-reader (a test-only gem).
module PdfReading
  # The texts drawn on a page, in drawing order (the table, then the header and footer stamp):
  # pdf-reader decodes the embedded fonts glyph by glyph; glyphs on one line closer than a cell's
  # padding are one text, a gap wider than a hairline being a space.
  def drawn_texts(pdf, page: 1)
    glyphs = PDF::Reader.new(StringIO.new(pdf)).page(page).runs(merge: false, skip_zero_width: true)
    glyphs.slice_when { |a, b| a.y != b.y || (b.x - a.endx).abs > 4 }.map { |text| join_glyphs(text) }
  end

  def join_glyphs(glyphs)
    glyphs.each_cons(2).map { |a, b| b.x - a.endx > 0.5 ? "#{a.text} " : a.text }.join + glyphs.last.text
  end

  def page_count(pdf)
    PDF::Reader.new(StringIO.new(pdf)).page_count
  end

  def fonts(pdf)
    pdf.scan(%r{/BaseFont /(?:\h{6}\+)?([\w-]+)}).flatten.uniq.sort
  end
end
