# frozen_string_literal: true

module ThecoreDownloadDocuments
  # prawn-table never splits a row: one taller than a page is cut at the page's bottom and its text is
  # lost (#13). PageRows turns such a row into several rows, each cell's text continuing in the next
  # one, so the table carries it over the following pages; a cell that cannot fit any text on a page
  # (or a table header taller than a page) raises ArgumentError naming its row and column.
  class PageRows
    def initialize(pdf, widths)
      @pdf = pdf
      @widths = widths
    end

    # +data+ is the table headers then the rows, every cell a String; answers the rows to draw.
    def call(data)
      @headers, *rows = data
      room = @pdf.bounds.height - headers_height
      [@headers, *rows.each_with_index.flat_map { |row, index| split(row, room, "row #{index + 1}") }]
    end

    private

    def headers_height
      heights = @headers.each_with_index.map do |text, column|
        @pdf.make_cell(text, width: @widths[column], font_style: :bold).height
      end
      column = heights.index { |height| height > @pdf.bounds.height }
      raise ArgumentError, too_tall('table headers', column) if column

      heights.max.to_f
    end

    def split(row, room, name)
      return [row] if @pdf.make_table([row], column_widths: @widths).height <= room

      chunks = row.each_with_index.map { |text, column| chunks(text, column, room, name) }
      Array.new(chunks.map(&:size).max) { |index| chunks.map { |cell| cell[index].to_s } }
    end

    # The pieces of +text+ that each fill at most +room+ points of its column's cell.
    def chunks(text, column, room, name)
      box = text_box(column, room)
      pieces = []
      until text.empty?
        rest = Prawn::Text::Box.new(text, box).render(dry_run: true)
        raise ArgumentError, too_tall(name, column) if rest.length >= text.length

        pieces << text[0, text.length - rest.length].chomp
        text = rest
      end
      pieces
    end

    # The text area of a cell of +column+ that is +room+ points tall (prawn-table's padding taken off).
    def text_box(column, room)
      cell = @pdf.make_cell('', width: @widths[column])
      { document: @pdf, width: @widths[column] - cell.padding_left - cell.padding_right,
        height: room - cell.padding_top - cell.padding_bottom }
    end

    def too_tall(name, column)
      "pdf_table: #{name}, column #{column + 1} (#{@headers[column].lines.first.to_s.chomp}) cannot fit on a page"
    end
  end
end
