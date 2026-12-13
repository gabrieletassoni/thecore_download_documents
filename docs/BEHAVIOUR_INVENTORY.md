# Behaviour inventory: thecore_download_documents

- **ATOM**: thecore_download_documents, release line 3 (3.2.1)
- **Last full audit**: 2026-12-13 (every seam confirmed by the maintainer)
- **Seams**: [`ThecoreDownloadDocuments.pdf_table`](#thecoredownloaddocumentspdf_table) · [`ThecoreDownloadDocuments.csv_table`](#thecoredownloaddocumentscsv_table) · [Gem wiring and dependencies](#gem-wiring-and-dependencies)

The functional description of this ATOM and its test backlog (thecore ADR 0013). Entries are
drafted and confirmed seam by seam with the `behaviour-inventory` skill (thecore-skills plugin);
only `confirmed` entries drive `/tdd`, and test names start with the entry id (prefix `DLD-`). Inventory, tests and code change in the same commit.

Every shipped file belongs to one seam: `lib/thecore_download_documents.rb` (both helpers and the
requires), `lib/thecore_download_documents/page_rows.rb` (since 3.2.1, `pdf_table`'s row splitting,
DLD-009), `lib/thecore_download_documents/railtie.rb`, `lib/thecore_download_documents/version.rb` and
(since 3.2.0) the fonts under `lib/thecore_download_documents/fonts/` (Gem wiring; the fonts serve `pdf_table`).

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
`lib/thecore_download_documents.rb:20-44`: an A4 landscape PDF (Prawn, DejaVu Sans bundled with the gem since 3.2.0) with the
table (headers first, bold) and the header and footer texts on every page, plus the `send_data`
options. Answers `[pdf_bytes, { filename: "<filename>.pdf", type: "application/pdf" }]`. Caller:
thecore_spot_check_items' `check_items` (export `pdf`).

| id | risk | status | test |
| --- | --- | --- | --- |
| DLD-001 | host contract | confirmed | `test/pdf_table_test.rb` |
| DLD-003 | host contract | confirmed | `test/pdf_table_test.rb` |
| DLD-004 | host contract | confirmed | `test/pdf_table_test.rb` |
| DLD-005 | host contract | confirmed | `test/pdf_table_test.rb` |
| DLD-006 | other | confirmed | `test/pdf_table_test.rb` |
| DLD-007 | host contract | confirmed | `test/pdf_table_test.rb` |
| DLD-008 | host contract | confirmed | `test/pdf_table_test.rb` |
| DLD-009 | other | confirmed | `test/pdf_table_test.rb` |
| DLD-010 | other | confirmed | `test/pdf_table_test.rb` |
| DLD-011 | security | confirmed | `test/pdf_table_test.rb` |


**DLD-001 The caller's rows are not modified.** Given `rows = [['Rossi', 8]]`, when
`pdf_table(header, footer, rows, %w[Name Hours], 'hours')` renders, then `rows` is still
`[['Rossi', 8]]`, and the PDF draws `Name`, `Hours` first, in bold, then `Rossi`,
`8` (#3); the headers are DejaVu Sans Bold since 3.2.0 (DLD-008).

**DLD-003 The table, the header and the footer.** Given header `{ left: "L", center: "C", right: "R" }`,
the same footer, `rows = [["a", 1]]` and `table_headers = %w[A B]`, when `pdf_table(..., "x")`, then
the answer is a String starting with `%PDF-` and `{ filename: "x.pdf", type: "application/pdf" }`;
the drawn texts are `A`, `B`, `a`, `1`, then the header's `L`, `C`, `R` (left, centre and right
aligned, size 8, at the top) and the footer's `L`, `C`, `R` (size 8, 18 pt above the bottom margin);
the page is A4 landscape (`/MediaBox [0 0 841.89 595.28]`).

**DLD-004 Header and footer on every page.** Given 2,000 rows of two short cells, when rendered, then
the PDF has 106 pages (1.4 s, 1,389,504 bytes; 100 pages with Helvetica before 3.2.0), the header and footer are drawn once as a stamp and
painted on every page (`/Stamp1 Do` once per page); the table headers are repeated at the top of every
page (`header: true`, read only).

**DLD-005 Missing parts are blank, not errors.** Given `rows = []` or `rows = nil`, when rendered,
then the PDF has only the table headers (`A`, `B`) and the header and footer; given header and footer
`{}`, nothing is drawn for them (each missing key is `""`); given rows of different lengths
(`[["a"], ["b", 2, 3]]`), the table is drawn with the cells each row has; a `nil` cell is an empty cell.
Given `table_headers = []` and `rows = []`, it raises `NoMethodError` (`undefined method '+' for nil`,
from prawn-table).

**DLD-006 Header and footer are forgiving.** Given header and footer `nil`, then nothing is drawn for
them; given header `{ "left" => "SL", center: 8 }` and footer `{ "right" => :done }`, then `SL`, `8`
and `done` are drawn: a `nil` header or footer is `{}`, String and Symbol keys are both read and every
value goes through `to_s`. Fixed in 3.2.0 (#6): before it, `nil` raised `NoMethodError`, a non-String
value raised `undefined method 'encode'` and String keys were silently ignored.

**DLD-007 Every cell is drawn as its `to_s`.** Given table headers `[:name, 2]` and the rows
`[:sym, Date.new(2026, 12, 13)]`, `[Time.utc(2026, 12, 13, 10), BigDecimal("4.50")]` and
`[{ a: 1 }, nil]`, then the PDF draws `name`, `2`, `sym`, `2026-12-13`, `2026-12-13 10:00:00 UTC`,
`4.5`, the Hash's `to_s` and an empty cell for `nil`: `pdf_table` accepts the rows `csv_table` does
(DLD-015). Fixed in 3.2.0 (#5): before it, a `Date`, `Time` or `Symbol` cell raised
`Prawn::Errors::UnrecognizedTableContent` and a Hash cell `NoMethodError`.

**DLD-008 Text is drawn in the bundled DejaVu Sans.** Given cells `"Łódź"`, `"Привет"`,
`"Città perché €"` and `"✓ ok"`, the header `{ left: "✓ header" }` and the footer
`{ right: "Ελληνικά" }`, then all of them are drawn: the whole document uses DejaVu Sans 2.37 (bold for
the table headers), shipped in `lib/thecore_download_documents/fonts/` with its licence and embedded
as subsets (`/BaseFont /<tag>+DejaVuSans`, `DejaVuSans-Bold`); sizes and layout are unchanged. A
character the font lacks (an emoji, `"😀 x"`) raises nothing and is drawn as the font's missing-glyph
box. Fixed in 3.2.0 (#4): before it, the built-in Helvetica accepted only Windows-1252 and `"Łódź"`,
`"😀"` or a `"✓"` in the header raised `Prawn::Errors::IncompatibleStringEncoding`.

**DLD-009 A table wider than the page raises; a cell taller than a page continues on the next pages.**
Given 40 columns of `"abcdefghij"`, then `Prawn::Errors::CannotFit` ("Table's width was set too small
to contain its contents (min width 813.7600000000007, requested 769.89)"; 37 such columns fit, with
DejaVu Sans since 3.2.0). Given a row taller than what a page holds below the table headers (a cell of
200 lines, or of 5,000 `x`), when rendered, then the row becomes several rows of the same column
widths, each cell's text continuing in the next one, drawn over the following pages under the
repeated table headers: every line `line 0`..`line 199` and all 5,000 `x` are drawn, in order, and the
row's other cells are drawn once, in its first piece; the rows before and after it are unchanged. A
cell that cannot fit any text on a page raises `ArgumentError` naming its row (1-based in `rows`) and
column (1-based, with the first line of its header): table headers of 34 lines leave no room for a
body line, so `"pdf_table: row 1, column 2 (h0) cannot fit on a page"`; a table header taller than a
page raises `"pdf_table: table headers, column 2 (h0) cannot fit on a page"`. Splitting is in
`ThecoreDownloadDocuments::PageRows` (`lib/thecore_download_documents/page_rows.rb`), since prawn-table
never splits a row. Fixed in 3.2.1 (#13): before it, prawn-table moved such a row to a new page and cut
it at the page's bottom with no error (5,000 `x`: 3,640 drawn; 200 lines: `line 0`..`line 34` drawn,
the rest lost).

**DLD-010 Cell text is drawn literally.** Given a cell `"<b>x</b>"`, then the PDF draws `<b>x</b>` as
text (no inline formatting).

**DLD-011 The filename is used as given.** Given filename `"../../etc/passwd"`, then the options are
`{ filename: "../../etc/passwd.pdf", … }`; `nil` gives `".pdf"`. The helper writes no file: the name
only reaches the `Content-Disposition` header through the caller's `send_data`, which quotes and
escapes it, and browsers keep only the base name (read only). The only caller builds it from a
translation and a timestamp.

## `ThecoreDownloadDocuments.csv_table`

`ThecoreDownloadDocuments.csv_table(rows, table_headers, filename)` in
`lib/thecore_download_documents.rb:46-57`: the headers then the rows as CSV (`CSV.generate`, default
options: comma, `"\n"`, double-quote quoting), plus the `send_data` options. Answers
`[csv_string, { filename: "<filename>.csv", type: "text/csv" }]`. Caller: thecore_spot_check_items'
`check_items` (export `csv`).

| id | risk | status | test |
| --- | --- | --- | --- |
| DLD-002 | host contract | confirmed | `test/csv_table_test.rb` |
| DLD-012 | host contract | confirmed | `test/csv_table_test.rb` |
| DLD-013 | other | confirmed | `test/csv_table_test.rb` |
| DLD-014 | security | confirmed | `test/csv_table_test.rb` |
| DLD-015 | other | confirmed | `test/csv_table_test.rb` |
| DLD-016 | host contract | confirmed | `test/csv_table_test.rb` |
| DLD-017 | security | confirmed | `test/csv_table_test.rb` |


**DLD-002 The caller's rows are not modified.** Given `rows = [['Rossi', 8]]`, when
`csv_table(rows, %w[Name Hours], 'hours')` renders, then `rows` is still `[['Rossi', 8]]` and the
CSV is `"﻿Name,Hours\nRossi,8\n"` (#3; the BOM since 3.2.0, DLD-016).

**DLD-012 Headers then rows, quoted where needed.** Given `rows = [["Rossi, Mario", 8], ["Bianchi", 4.5]]`
and `%w[Name Hours]`, when `csv_table(rows, headers, "hours")`, then
`"﻿Name,Hours\n\"Rossi, Mario\",8\nBianchi,4.5\n"` and `{ filename: "hours.csv", type: "text/csv" }`;
a cell `a"b` is written `"a""b"` and a cell with a newline is quoted (`"c\nd"`). The BOM leads every
CSV since 3.2.0 (DLD-016).

**DLD-013 Missing parts.** Given `rows = nil`, then `"﻿A,B\n"`; given `rows = []` and headers
`[]`, then `"﻿\n"`; a `nil` cell is empty (`"a,\n"`); rows of different lengths are written as
they are (`"A,B\na\nb,2,3\n"`). The BOM leads every CSV since 3.2.0 (DLD-016).

**DLD-014 Cells that would be formulas get a leading quote.** Given the headers `["=H", "B"]` and the
row `["=1+2", "+SUM(A1)", "-3", "@cmd", "=HYPERLINK(\"http://x\")", -3, 4.5, "a=b"]`, then the lines are
`'=H,B` and `'=1+2,'+SUM(A1),'-3,'@cmd,"'=HYPERLINK(""http://x"")",-3,4.5,a=b`: a String cell
starting with `=`, `+`, `-` or `@` is written with a leading `'` (OWASP advice), numbers stay numbers.
Fixed in 3.2.0 (#7): before it, such cells were written as they were, so a typed value became a
formula in Excel or LibreOffice.

**DLD-015 Any cell is written with `to_s`.** Given the row
`[:sym, Date.new(2026, 12, 13), Time.utc(2026, 12, 13, 10), BigDecimal("4.50"), 4.5, true, %w[x y]]`,
then `sym,2026-12-13,2026-12-13 10:00:00 UTC,4.5,4.5,true,"[""x"", ""y""]"` (a nested Array is
written as its `inspect`, quoted); a row that is a Hash raises `NoMethodError` (callers pass arrays of
arrays; maintainer, 2026-12-13: keep).

**DLD-016 UTF-8 with the byte-order mark, comma separated.** Given `[["Città", "€"]]`, then
`"﻿A,B\nCittà,€\n"`: every CSV starts with the UTF-8 BOM (`EF BB BF`) and is tagged UTF-8 (an
ASCII-only one too); the separator is the comma. Fixed in 3.2.0 (#8): before it, there was no BOM
(Excel with Italian settings showed `CittÃ `) and an ASCII-only CSV was tagged `US-ASCII`.

**DLD-017 The filename is used as given.** Given filename `"../../etc/passwd"`, then
`{ filename: "../../etc/passwd.csv", type: "text/csv" }`; no file is written (as DLD-011).

## Gem wiring and dependencies

`lib/thecore_download_documents.rb` (requires `matrix`, `prawn`, `prawn/table`, `csv`, the
Railtie and `PageRows`), `ThecoreDownloadDocuments::Railtie` (an empty `Rails::Railtie`, kept so a host and the Dummy
boot test find the gem among the railties) and the gemspec (`rails >= 8.1, < 8.2`, `prawn ~> 2.2`,
`prawn-table ~> 0.2`, `matrix ~> 0.4`, `csv ~> 3.0`). Since 3.2.0 (#9) the gem depends on no Thecore
ATOM, so the Dummy app is a plain Rails app (no Devise `User`, `Ability` or asset stubs); its only
caller, thecore_spot_check_items, still gets RailsAdmin through thecore_dataentry_commons, which it
requires first. The commented rake file was deleted in 3.2.0 (#10).

| id | risk | status | test |
| --- | --- | --- | --- |
| DLD-018 | host contract | confirmed | `test/gem_wiring_test.rb` |
| DLD-019 | other | confirmed | `test/gem_wiring_test.rb` |


**DLD-018 Requiring the gem.** Given a host whose bundle has thecore_download_documents, when Bundler
requires it, then `ThecoreDownloadDocuments` (with `pdf_table` and `csv_table`), `Prawn::Document`,
`Prawn::Table` and `CSV` are defined and `ThecoreDownloadDocuments::Railtie` is among
`Rails.application.railties`; RailsAdmin and `ThecoreUiCommons` are not loaded by this gem (a host
gets them from its own dependencies). Fixed in 3.2.0 (#9): before it, the gem required
`thecore_ui_rails_admin` and declared it and `thecore_ui_commons`, so every host installing it loaded
RailsAdmin.

**DLD-019 No initializer, no task, no route; five runtime dependencies.** Given the gem, then its
runtime dependencies are `csv`, `matrix`, `prawn`, `prawn-table` and `rails`; it ships no `app`,
`config` or `db` file and, besides `lib/thecore_download_documents.rb` and
`lib/thecore_download_documents/` (the Railtie, the version and the fonts), only `MIT-LICENSE`,
`README.md` and `Rakefile`: no initializer, rake task, route, migration, seed or translation. Fixed in
3.2.0 (#9, #10): before it, it also declared `thecore_ui_rails_admin` and `thecore_ui_commons` and
shipped a commented rake file (`lib/tasks/thecore_download_documents_tasks.rake`).

## Optional integrations

Every guard on a constant outside the gemspec's dependency closure, classified at the ATOM test
standard adoption (#2, 2026-12-10) per thecore ADR 0014 and checked again by the full draft of
2026-12-13: there is none. The gem requires `matrix`, `prawn`, `prawn/table` and
`csv` unconditionally (no Thecore ATOM since 3.2.0, #9), all in its gemspec; the helpers take plain Ruby values and
call nothing of the host (the caller's `send_data` is the caller's).

| guard | seam | kind | action |
| --- | --- | --- | --- |
