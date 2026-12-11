# Behaviour inventory: thecore_download_documents

- **ATOM**: thecore_download_documents, release line 3 (3.1.1)
- **Last full audit**: none
- **Seams**: [`ThecoreDownloadDocuments.pdf_table`](#thecoredownloaddocumentspdf_table) (partly drafted) · [`ThecoreDownloadDocuments.csv_table`](#thecoredownloaddocumentscsv_table) (partly drafted)

The functional description of this ATOM and its test backlog (thecore ADR 0013). Entries are
drafted and confirmed seam by seam with the `behaviour-inventory` skill (thecore-skills plugin);
only `confirmed` entries drive `/tdd`, and test names start with the entry id (prefix `DLD-`). Inventory, tests and code change in the same commit.

## `ThecoreDownloadDocuments.pdf_table`

`ThecoreDownloadDocuments.pdf_table(header, footer, rows, table_headers, filename)` in
`lib/thecore_download_documents.rb`: an A4 landscape PDF with the table (headers first, bold) and
the header and footer texts on every page, plus the `send_data` options. Only the entry from #3 is
written so far; the rest of the seam (covered by `test/pdf_table_test.rb`) is not drafted.

| id | risk | status | test |
| --- | --- | --- | --- |
| DLD-001 | host contract | confirmed | `test/pdf_table_test.rb` |

**DLD-001 The caller's rows are not modified.** Given `rows = [['Rossi', 8]]`, when
`pdf_table(header, footer, rows, %w[Name Hours], 'hours')` renders, then `rows` is still
`[['Rossi', 8]]`, and the PDF draws `Name`, `Hours` first, in bold (Helvetica-Bold), then `Rossi`,
`8` (#3).

## `ThecoreDownloadDocuments.csv_table`

`ThecoreDownloadDocuments.csv_table(rows, table_headers, filename)` in
`lib/thecore_download_documents.rb`: the headers then the rows as CSV, plus the `send_data`
options. Only the entry from #3 is written so far; the rest of the seam (covered by
`test/csv_table_test.rb`) is not drafted.

| id | risk | status | test |
| --- | --- | --- | --- |
| DLD-002 | host contract | confirmed | `test/csv_table_test.rb` |

**DLD-002 The caller's rows are not modified.** Given `rows = [['Rossi', 8]]`, when
`csv_table(rows, %w[Name Hours], 'hours')` renders, then `rows` is still `[['Rossi', 8]]` and the
CSV is still `"Name,Hours\nRossi,8\n"` (#3).

## Optional integrations

Every guard on a constant outside the gemspec's dependency closure, classified at the ATOM test
standard adoption (#2, 2026-12-10) per thecore ADR 0014: there is none. The gem requires
`thecore_ui_rails_admin`, `matrix`, `prawn`, `prawn/table` and `csv` unconditionally, all in its
gemspec.

| guard | seam | kind | action |
| --- | --- | --- | --- |
