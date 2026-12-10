This is part of Thecore framework: https://github.com/gabrieletassoni/thecore/tree/release/3

`ThecoreDownloadDocuments.pdf_table(header, footer, rows, table_headers, filename)` renders `rows`
as an A4 landscape PDF table with `header`/`footer` texts (`:left`, `:center`, `:right`) on every
page; `ThecoreDownloadDocuments.csv_table(rows, table_headers, filename)` renders them as CSV. Both
return the document and the options for `send_data`.

CI, tests and release: see `CLAUDE.md` (the ATOM test standard, thecore docs/GUIDE.md section 4.2.3).
