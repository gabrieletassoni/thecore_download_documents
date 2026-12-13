This is part of Thecore framework: https://github.com/gabrieletassoni/thecore/tree/release/3

`ThecoreDownloadDocuments.pdf_table(header, footer, rows, table_headers, filename)` renders `rows`
as an A4 landscape PDF table with `header`/`footer` texts (`:left`, `:center`, `:right`, String or
Symbol keys, `nil` for none) on every page, in the bundled DejaVu Sans (any UTF-8 text the font
covers; every cell is written as its `to_s`; a cell taller than a page continues on the next pages,
and one that cannot fit any text on a page raises `ArgumentError` naming its row and column); `ThecoreDownloadDocuments.csv_table(rows, table_headers,
filename)` renders them as UTF-8 CSV with a byte-order mark, a `'` before any String cell starting
with `=`, `+`, `-` or `@` (no formulas in spreadsheets). Both return the document and the options for
`send_data`.

The fonts in `lib/thecore_download_documents/fonts/` are DejaVu Sans 2.37 (Bitstream Vera licence,
DejaVu changes in the public domain; see the `LICENSE` there).

CI, tests and release: see `CLAUDE.md` (the ATOM test standard, thecore docs/GUIDE.md section 4.2.3).
