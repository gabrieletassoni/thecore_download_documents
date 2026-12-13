# Behaviour inventory: thecore_download_documents

- **ATOM**: thecore_download_documents, release line 3 (3.1.1)
- **Last full audit**: none (full draft 2026-12-13, Phase B of thecore#43; to confirm)
- **Seams**: [`ThecoreDownloadDocuments.pdf_table`](#thecoredownloaddocumentspdf_table) · [`ThecoreDownloadDocuments.csv_table`](#thecoredownloaddocumentscsv_table) · [Gem wiring and dependencies](#gem-wiring-and-dependencies)

The functional description of this ATOM and its test backlog (thecore ADR 0013). Entries are
drafted and confirmed seam by seam with the `behaviour-inventory` skill (thecore-skills plugin);
only `confirmed` entries drive `/tdd`, and test names start with the entry id (prefix `DLD-`). Inventory, tests and code change in the same commit.

Every shipped file belongs to one seam: `lib/thecore_download_documents.rb` (both helpers and the
requires), `lib/thecore_download_documents/railtie.rb`, `lib/thecore_download_documents/version.rb` and
the empty rake file `lib/tasks/thecore_download_documents_tasks.rake` (Gem wiring).

Values below come from probes in the Dummy app on PostgreSQL on 2026-12-13 (scratch database
`probe_dld_s4`, a scratch test deleted afterwards, output kept outside the repo), with the bundle CI
resolves after `bundle update` (rails 8.1.4.1, prawn 2.5.0, prawn-table 0.2.2, csv 3.3.7,
thecore_ui_rails_admin 3.13.0, thecore_ui_commons 3.7.0). "Read only" marks a value taken from the
code without a probe.

Callers: five release/3 hosts resolve thecore_download_documents 3.1.1, all through
thecore_spot_check_items 3.2.0: mytrack-default, mywarehouse-bancolini, mywarehouse-default,
mywarehouse-depetro and mywarehouse-imas. MyTask IMAS (the backend) and the other five hosts
(mydeli-default, mydeli-luxottica, myiot-default, myprint-default, mytask-default) do not resolve it.
No host Gemfile names it directly (only a commented `path:` line). The only call sites are in
thecore_spot_check_items' `check_items` root action (`lib/root_actions/check_items.rb:70` and `:72`):
`send_data(*ThecoreDownloadDocuments.pdf_table(header, footer, rows, table_headers, filename))` and
`send_data(*ThecoreDownloadDocuments.csv_table(rows, table_headers, filename))`, with rows from
`ThecoreSpotCheckItemsHelpers.get_rows_and_headers` (`pluck(:description, "items.description", :item_id)`,
the third column replaced by the translated `found` / `not_found`: Strings and `nil`), header and
footer texts from the `check` settings or translations, and filename
`"<check_list translated, dashed, downcased>-<created_at %Y%m%d%H%M%S%L>"`.

## `ThecoreDownloadDocuments.pdf_table`

`ThecoreDownloadDocuments.pdf_table(header, footer, rows, table_headers, filename)` in
`lib/thecore_download_documents.rb:10-42`: an A4 landscape PDF (Prawn, built-in Helvetica) with the
table (headers first, bold) and the header and footer texts on every page, plus the `send_data`
options. Answers `[pdf_bytes, { filename: "<filename>.pdf", type: "application/pdf" }]`. Caller:
thecore_spot_check_items' `check_items` (export `pdf`).

| id | risk | status | test |
| --- | --- | --- | --- |
| DLD-001 | host contract | confirmed | `test/pdf_table_test.rb` |
| DLD-003 | host contract | proposed | existing, not id-named: `test/pdf_table_test.rb` |
| DLD-004 | host contract | proposed | existing, not id-named: `test/pdf_table_test.rb` |
| DLD-005 | host contract | proposed | none |
| DLD-006 | other | proposed | none |
| DLD-007 | host contract | proposed | none |
| DLD-008 | host contract | proposed | none |
| DLD-009 | other | proposed | none |
| DLD-010 | other | proposed | none |
| DLD-011 | security | proposed | none |

**Open questions**

1. DLD-008, any text outside Windows-1252 (`Łódź`, `✓`, an emoji, Cyrillic, Chinese) in a cell or in
   the header or footer raises `Prawn::Errors::IncompatibleStringEncoding`, so the whole download is a
   500: the built-in Helvetica has no UTF-8. An item description pasted from a supplier is enough.
   Options: (a) keep; **(b) ★ recommended**: embed a UTF-8 TrueType font shipped with the gem (e.g.
   DejaVu Sans, free licence) for the whole document, same layout; (c) replace characters Helvetica
   cannot draw with `?` (no font, but text is lost).
2. DLD-007, a cell that is not a String, Integer, Float or `nil` raises: a `Date`, `Time` or `Symbol`
   raises `Prawn::Errors::UnrecognizedTableContent`, a Hash raises `NoMethodError` (a `BigDecimal` alone was not probed);
   `csv_table` writes all of them (DLD-015). Options: (a) keep (callers pass Strings and numbers);
   **(b) ★ recommended**: convert every cell with `to_s` (`nil` stays empty), so both helpers accept the
   same rows; (c) raise an `ArgumentError` naming the row and column.
3. DLD-009, more columns than fit across an A4 landscape page raise `Prawn::Errors::CannotFit`
   (40 columns of 10 characters: min width 799.84, requested 769.89). Options: **(a) ★ recommended**:
   keep (the caller chooses its columns; the error is explicit); (b) shrink the font until the table
   fits; (c) let the caller pass `page_size` / `font_size`.
4. DLD-006, a `nil` header or footer raises `NoMethodError` (`undefined method '[]' for nil`); a header
   value that is not a String (`{ left: 8 }`) raises `undefined method 'encode'`; string keys
   (`{ "left" => ... }`) are silently ignored. Options: (a) keep; **(b) ★ recommended**: treat `nil` as
   `{}`, read keys with indifferent access and `to_s` the values; (c) raise an `ArgumentError`.

**DLD-001 The caller's rows are not modified.** Given `rows = [['Rossi', 8]]`, when
`pdf_table(header, footer, rows, %w[Name Hours], 'hours')` renders, then `rows` is still
`[['Rossi', 8]]`, and the PDF draws `Name`, `Hours` first, in bold (Helvetica-Bold), then `Rossi`,
`8` (#3).

**DLD-003 The table, the header and the footer.** Given header `{ left: "L", center: "C", right: "R" }`,
the same footer, `rows = [["a", 1]]` and `table_headers = %w[A B]`, when `pdf_table(..., "x")`, then
the answer is a String starting with `%PDF-` and `{ filename: "x.pdf", type: "application/pdf" }`;
the drawn texts are `A`, `B`, `a`, `1`, then the header's `L`, `C`, `R` (left, centre and right
aligned, size 8, at the top) and the footer's `L`, `C`, `R` (size 8, 18 pt above the bottom margin);
the page is A4 landscape (`/MediaBox [0 0 841.89 595.28]`).

**DLD-004 Header and footer on every page.** Given 2,000 rows of two short cells, when rendered, then
the PDF has 100 pages (1.6 s, 1,389,511 bytes), the header and footer are drawn once as a stamp and
painted on every page (`/Stamp1 Do` once per page); the table headers are repeated at the top of every
page (`header: true`, read only).

**DLD-005 Missing parts are blank, not errors.** Given `rows = []` or `rows = nil`, when rendered,
then the PDF has only the table headers (`A`, `B`) and the header and footer; given header and footer
`{}`, nothing is drawn for them (each missing key is `""`); given rows of different lengths
(`[["a"], ["b", 2, 3]]`), the table is drawn with the cells each row has; a `nil` cell is an empty cell.
Given `table_headers = []` and `rows = []`, it raises `NoMethodError` (`undefined method '+' for nil`,
from prawn-table).

**DLD-006 Header and footer must be Hashes of Strings with Symbol keys.** Given header `nil`, then
`NoMethodError` (`undefined method '[]' for nil`); given `{ left: 8 }`, then `NoMethodError`
(`undefined method 'encode' for an instance of Integer`); given `{ "left" => "SL" }`, then the PDF
draws no header text (`SL` absent). Open question 4.

**DLD-007 Cells must be Strings, Integers, Floats or nil.** Given a row `[:sym, Date.new(2026, 12, 13)]`
or `[Time.utc(2026, 12, 13, 10), BigDecimal("4.50")]`, then `Prawn::Errors::UnrecognizedTableContent`
(raised by the first cell; a `BigDecimal` alone was not probed);
given `[{ a: 1 }, 2]`, then `NoMethodError` (`undefined method 'a=' for an instance of Prawn::Table::Cell::Text`).
Open question 2.

**DLD-008 Text must fit Windows-1252.** Given a cell `"Città perché €"`, then it is drawn (as
Windows-1252); given a cell `"Łódź"` or `"😀"`, or the header `{ left: "✓ ok" }`, then
`Prawn::Errors::IncompatibleStringEncoding` ("Your document includes text that's not compatible with
the Windows-1252 character set. …"). Open question 1.

**DLD-009 A table wider than the page raises.** Given 40 columns of `"abcdefghij"`, then
`Prawn::Errors::CannotFit` ("Table's width was set too small to contain its contents (min width
799.8399999999996, requested 769.89)"); a single 5,000-character cell wraps inside its column, and a
cell of 200 lines continues on the next page (2 pages). Open question 3.

**DLD-010 Cell text is drawn literally.** Given a cell `"<b>x</b>"`, then the PDF draws `<b>x</b>` as
text (no inline formatting).

**DLD-011 The filename is used as given.** Given filename `"../../etc/passwd"`, then the options are
`{ filename: "../../etc/passwd.pdf", … }`; `nil` gives `".pdf"`. The helper writes no file: the name
only reaches the `Content-Disposition` header through the caller's `send_data`, which quotes and
escapes it, and browsers keep only the base name (read only). The only caller builds it from a
translation and a timestamp.

## `ThecoreDownloadDocuments.csv_table`

`ThecoreDownloadDocuments.csv_table(rows, table_headers, filename)` in
`lib/thecore_download_documents.rb:44-52`: the headers then the rows as CSV (`CSV.generate`, default
options: comma, `"\n"`, double-quote quoting), plus the `send_data` options. Answers
`[csv_string, { filename: "<filename>.csv", type: "text/csv" }]`. Caller: thecore_spot_check_items'
`check_items` (export `csv`).

| id | risk | status | test |
| --- | --- | --- | --- |
| DLD-002 | host contract | confirmed | `test/csv_table_test.rb` |
| DLD-012 | host contract | proposed | existing, not id-named: `test/csv_table_test.rb` |
| DLD-013 | other | proposed | none |
| DLD-014 | security | proposed | none |
| DLD-015 | other | proposed | none |
| DLD-016 | host contract | proposed | none |
| DLD-017 | security | proposed | none |

**Open questions**

1. DLD-014, cells starting with `=`, `+`, `-` or `@` are written as they are
   (`=HYPERLINK("http://x")`), so a value typed by a user (an item description) becomes a formula when
   the CSV is opened in Excel or LibreOffice (CSV/formula injection). Options: (a) keep;
   **(b) ★ recommended**: prefix such a String cell with `'` (OWASP advice), numbers left alone, so a
   negative number `-3` stays a number; (c) prefix every String cell starting with those characters,
   numbers included as strings.
2. DLD-016, the CSV is UTF-8 without a byte-order mark and comma-separated: Excel with Italian
   settings opens it as one column and shows `CittÃ `. Options: (a) keep (LibreOffice and scripts read
   it fine); **(b) ★ recommended**: prepend the UTF-8 BOM (`"﻿"`), so Excel reads the accents,
   separator unchanged (backward compatible for scripts that strip a BOM); (c) BOM and `;` separator
   (Italian Excel opens it in columns, but every other reader must change).
3. DLD-015, a row that is not an Array (`[{ a: 1 }]`) raises `NoMethodError`
   (`undefined method 'collect' for nil`), while `pdf_table` and `csv_table` both accept `nil` rows.
   Options: **(a) ★ recommended**: keep (callers pass arrays of arrays); (b) raise an `ArgumentError`
   naming the row.

**DLD-002 The caller's rows are not modified.** Given `rows = [['Rossi', 8]]`, when
`csv_table(rows, %w[Name Hours], 'hours')` renders, then `rows` is still `[['Rossi', 8]]` and the
CSV is still `"Name,Hours\nRossi,8\n"` (#3).

**DLD-012 Headers then rows, quoted where needed.** Given `rows = [["Rossi, Mario", 8], ["Bianchi", 4.5]]`
and `%w[Name Hours]`, when `csv_table(rows, headers, "hours")`, then
`"Name,Hours\n\"Rossi, Mario\",8\nBianchi,4.5\n"` and `{ filename: "hours.csv", type: "text/csv" }`;
a cell `a"b` is written `"a""b"` and a cell with a newline is quoted (`"c\nd"`).

**DLD-013 Missing parts.** Given `rows = nil`, then `"A,B\n"`; given `rows = []` and headers `[]`,
then `"\n"`; a `nil` cell is empty (`"a,\n"`); rows of different lengths are written as they are
(`"A,B\na\nb,2,3\n"`).

**DLD-014 Cells are written as they are, formulas included.** Given the row
`["=1+2", "+SUM(A1)", "-3", "@cmd", "=HYPERLINK(\"http://x\")"]`, then the line is
`=1+2,+SUM(A1),-3,@cmd,"=HYPERLINK(""http://x"")"`. Open question 1.

**DLD-015 Any cell is written with `to_s`.** Given the row
`[:sym, Date.new(2026, 12, 13), Time.utc(2026, 12, 13, 10), BigDecimal("4.50"), 4.5, true]`, then
`sym,2026-12-13,2026-12-13 10:00:00 UTC,4.5,4.5,true`; a nested Array is written as its `inspect`,
quoted (`"[""x"", ""y""]"`); a row that is a Hash raises `NoMethodError`. Open question 3.

**DLD-016 UTF-8, no BOM, comma.** Given `[["Città", "€"]]`, then `"A,B\nCittà,€\n"` encoded UTF-8
with no byte-order mark; a CSV of ASCII text only is tagged `US-ASCII`; a binary (`ASCII-8BIT`) cell
`"caf\xC3\xA9"` is copied byte for byte. Open question 2.

**DLD-017 The filename is used as given.** Given filename `"../../etc/passwd"`, then
`{ filename: "../../etc/passwd.csv", type: "text/csv" }`; no file is written (as DLD-011).

## Gem wiring and dependencies

`lib/thecore_download_documents.rb:1-6` (requires `thecore_ui_rails_admin`, `matrix`, `prawn`,
`prawn/table`, `csv` and the Railtie), `ThecoreDownloadDocuments::Railtie` (an empty
`Rails::Railtie`: no initializer, no rake task), the empty rake file and the gemspec
(`rails >= 8.1, < 8.2`, `thecore_ui_commons ~> 3.0`, `thecore_ui_rails_admin ~> 3.0`, `prawn ~> 2.2`,
`prawn-table ~> 0.2`, `matrix ~> 0.4`, `csv ~> 3.0`).

| id | risk | status | test |
| --- | --- | --- | --- |
| DLD-018 | host contract | proposed | existing, not id-named: `test/dummy_boot_smoke_test.rb` |
| DLD-019 | other | proposed | none |

**Open questions**

1. DLD-019, the helpers use only Prawn, prawn-table and CSV, yet the gem requires
   `thecore_ui_rails_admin` and declares `thecore_ui_commons` (and `matrix`, which Prawn 2.5 already
   declares itself): every host that installs it loads RailsAdmin. Options: (a) keep (every host using
   it already has RailsAdmin); **(b) ★ recommended**: drop the `require "thecore_ui_rails_admin"` and
   the `thecore_ui_rails_admin` / `thecore_ui_commons` dependencies, keeping `rails`, `prawn`,
   `prawn-table`, `csv` (backward compatible: the only caller, thecore_spot_check_items, gets RailsAdmin
   on its own); (c) also drop `matrix`.
2. The Railtie and the rake file are empty: the gem needs no Rails hook. Options: **(a) ★ recommended**:
   keep the Railtie (the Dummy boot test finds the gem by it) and delete the commented rake file;
   (b) keep both; (c) drop both and make the gem a plain library.

**DLD-018 Requiring the gem.** Given a host whose bundle has thecore_download_documents, when Bundler
requires it, then `ThecoreDownloadDocuments`, `Prawn::Document`, `Prawn::Table` and `CSV` are
defined, `ThecoreDownloadDocuments::Railtie` is among `Rails.application.railties`, and
`thecore_ui_rails_admin` (with `ThecoreUiCommons`) is loaded.

**DLD-019 No initializer, no task, no route.** Given the app booted, then the gem adds no
initializer, rake task, route, migration, seed or translation (read only).

## Optional integrations

Every guard on a constant outside the gemspec's dependency closure, classified at the ATOM test
standard adoption (#2, 2026-12-10) per thecore ADR 0014 and checked again by the full draft of
2026-12-13: there is none. The gem requires `thecore_ui_rails_admin`, `matrix`, `prawn`,
`prawn/table` and `csv` unconditionally, all in its gemspec; the helpers take plain Ruby values and
call nothing of the host (the caller's `send_data` is the caller's).

| guard | seam | kind | action |
| --- | --- | --- | --- |
