# Behaviour inventory: thecore_download_documents

- **ATOM**: thecore_download_documents, release line 3 (3.1.1)
- **Last full audit**: 2026-12-13 (every seam confirmed by the maintainer)
- **Seams**: [`ThecoreDownloadDocuments.pdf_table`](#thecoredownloaddocumentspdf_table) · [`ThecoreDownloadDocuments.csv_table`](#thecoredownloaddocumentscsv_table) · [Gem wiring and dependencies](#gem-wiring-and-dependencies)

The functional description of this ATOM and its test backlog (thecore ADR 0013). Entries are
drafted and confirmed seam by seam with the `behaviour-inventory` skill (thecore-skills plugin);
only `confirmed` entries drive `/tdd`, and test names start with the entry id (prefix `DLD-`). Inventory, tests and code change in the same commit.

Every shipped file belongs to one seam: `lib/thecore_download_documents.rb` (both helpers and the
requires), `lib/thecore_download_documents/railtie.rb`, `lib/thecore_download_documents/version.rb` and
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
`lib/thecore_download_documents.rb:10-42`: an A4 landscape PDF (Prawn, DejaVu Sans bundled with the gem since 3.2.0) with the
table (headers first, bold) and the header and footer texts on every page, plus the `send_data`
options. Answers `[pdf_bytes, { filename: "<filename>.pdf", type: "application/pdf" }]`. Caller:
thecore_spot_check_items' `check_items` (export `pdf`).

| id | risk | status | test |
| --- | --- | --- | --- |
| DLD-001 | host contract | confirmed | `test/pdf_table_test.rb` |
| DLD-003 | host contract | confirmed | existing, not id-named: `test/pdf_table_test.rb` |
| DLD-004 | host contract | confirmed | existing, not id-named: `test/pdf_table_test.rb` |
| DLD-005 | host contract | confirmed | none |
| DLD-006 | other | disputed: [#6](https://github.com/gabrieletassoni/thecore_download_documents/issues/6) | none |
| DLD-007 | host contract | disputed: [#5](https://github.com/gabrieletassoni/thecore_download_documents/issues/5) | none |
| DLD-008 | host contract | confirmed | `test/pdf_table_test.rb` |
| DLD-009 | other | confirmed | none |
| DLD-010 | other | confirmed | none |
| DLD-011 | security | confirmed | none |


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

**DLD-006 Header and footer must be Hashes of Strings with Symbol keys.** *Today*: Given header `nil`, then
`NoMethodError` (`undefined method '[]' for nil`); given `{ left: 8 }`, then `NoMethodError`
(`undefined method 'encode' for an instance of Integer`); given `{ "left" => "SL" }`, then the PDF
draws no header text (`SL` absent). *Intended* (maintainer, 2026-12-13, [#6](https://github.com/gabrieletassoni/thecore_download_documents/issues/6)): a `nil` header or footer is `{}`, keys are read with indifferent access and values converted with `to_s`.

**DLD-007 Cells must be Strings, Integers, Floats or nil.** *Today*: Given a row `[:sym, Date.new(2026, 12, 13)]`
or `[Time.utc(2026, 12, 13, 10), BigDecimal("4.50")]`, then `Prawn::Errors::UnrecognizedTableContent`
(raised by the first cell; a `BigDecimal` alone was not probed);
given `[{ a: 1 }, 2]`, then `NoMethodError` (`undefined method 'a=' for an instance of Prawn::Table::Cell::Text`). *Intended* (maintainer, 2026-12-13, [#5](https://github.com/gabrieletassoni/thecore_download_documents/issues/5)): every cell (headers included) is converted with `to_s`, `nil` staying an empty cell: `[:sym, Date.new(2026, 12, 13)]` draws `sym`, `2026-12-13`.

**DLD-008 Text is drawn in the bundled DejaVu Sans.** Given cells `"Łódź"`, `"Привет"`,
`"Città perché €"` and `"✓ ok"`, the header `{ left: "✓ header" }` and the footer
`{ right: "Ελληνικά" }`, then all of them are drawn: the whole document uses DejaVu Sans 2.37 (bold for
the table headers), shipped in `lib/thecore_download_documents/fonts/` with its licence and embedded
as subsets (`/BaseFont /<tag>+DejaVuSans`, `DejaVuSans-Bold`); sizes and layout are unchanged. A
character the font lacks (an emoji, `"😀 x"`) raises nothing and is drawn as the font's missing-glyph
box. Fixed in 3.2.0 (#4): before it, the built-in Helvetica accepted only Windows-1252 and `"Łódź"`,
`"😀"` or a `"✓"` in the header raised `Prawn::Errors::IncompatibleStringEncoding`.

**DLD-009 A table wider than the page raises.** Given 40 columns of `"abcdefghij"`, then
`Prawn::Errors::CannotFit` ("Table's width was set too small to contain its contents (min width
813.7600000000007, requested 769.89)"; 37 such columns fit, with DejaVu Sans since 3.2.0); a single 5,000-character cell wraps inside its column, and a
cell of 200 lines continues on the next page (2 pages).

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
| DLD-012 | host contract | confirmed | existing, not id-named: `test/csv_table_test.rb` |
| DLD-013 | other | confirmed | none |
| DLD-014 | security | disputed: [#7](https://github.com/gabrieletassoni/thecore_download_documents/issues/7) | none |
| DLD-015 | other | confirmed | none |
| DLD-016 | host contract | disputed: [#8](https://github.com/gabrieletassoni/thecore_download_documents/issues/8) | none |
| DLD-017 | security | confirmed | none |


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

**DLD-014 Cells are written as they are, formulas included.** *Today*: Given the row
`["=1+2", "+SUM(A1)", "-3", "@cmd", "=HYPERLINK(\"http://x\")"]`, then the line is
`=1+2,+SUM(A1),-3,@cmd,"=HYPERLINK(""http://x"")"`. *Intended* (maintainer, 2026-12-13, [#7](https://github.com/gabrieletassoni/thecore_download_documents/issues/7)): a String cell starting with `=`, `+`, `-` or `@` is written with a leading `'`; numbers stay numbers.

**DLD-015 Any cell is written with `to_s`.** Given the row
`[:sym, Date.new(2026, 12, 13), Time.utc(2026, 12, 13, 10), BigDecimal("4.50"), 4.5, true]`, then
`sym,2026-12-13,2026-12-13 10:00:00 UTC,4.5,4.5,true`; a nested Array is written as its `inspect`,
quoted (`"[""x"", ""y""]"`); a row that is a Hash raises `NoMethodError`.

**DLD-016 UTF-8, no BOM, comma.** *Today*: Given `[["Città", "€"]]`, then `"A,B\nCittà,€\n"` encoded UTF-8
with no byte-order mark; a CSV of ASCII text only is tagged `US-ASCII`; a binary (`ASCII-8BIT`) cell
`"caf\xC3\xA9"` is copied byte for byte. *Intended* (maintainer, 2026-12-13, [#8](https://github.com/gabrieletassoni/thecore_download_documents/issues/8)): the CSV starts with the UTF-8 BOM and is UTF-8; the separator stays the comma.

**DLD-017 The filename is used as given.** Given filename `"../../etc/passwd"`, then
`{ filename: "../../etc/passwd.csv", type: "text/csv" }`; no file is written (as DLD-011).

## Gem wiring and dependencies

`lib/thecore_download_documents.rb` (requires `matrix`, `prawn`, `prawn/table`, `csv` and the
Railtie), `ThecoreDownloadDocuments::Railtie` (an empty `Rails::Railtie`, kept so a host and the Dummy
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
2026-12-13: there is none. The gem requires `thecore_ui_rails_admin`, `matrix`, `prawn`,
`prawn/table` and `csv` unconditionally, all in its gemspec; the helpers take plain Ruby values and
call nothing of the host (the caller's `send_data` is the caller's).

| guard | seam | kind | action |
| --- | --- | --- | --- |
