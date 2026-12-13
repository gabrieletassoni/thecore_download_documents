# Changelog

## [3.2.1] - 2026-12-13

### Fixed
- **A PDF cell taller than a page continues on the next pages** (#13, DLD-009): prawn-table never splits a row, so such a row was moved to a new page and cut at its bottom with no error (a 200-line cell drew 35 lines, a 5,000-character cell 3,640 characters). `pdf_table` now turns the row into several rows with the same column widths, each cell's text continuing in the next one, under the repeated table headers; no text is lost. A cell that cannot fit any text on a page (table headers taller than the page, or leaving no room for one line) raises `ArgumentError` naming the row and column, e.g. `pdf_table: row 1, column 2 (Notes) cannot fit on a page`. Rows that fit a page are drawn as before. Coverage floor raised to line 97.6%.

## [3.2.0] - 2026-12-13

Phase B of the ATOM test standard (gabrieletassoni/thecore#43): `docs/BEHAVIOUR_INVENTORY.md` confirmed by the maintainer (every seam, 19 entries), every entry covered by an id-named test (#11, #12), coverage floor raised to line 95.2%, branch 100%.

### Changed
- **PDFs use the bundled DejaVu Sans** (#4, DLD-008): any UTF-8 text the font covers (`Łódź`, `✓`, Cyrillic, Greek) is drawn instead of raising `Prawn::Errors::IncompatibleStringEncoding` (a 500 for the download). Regular and bold DejaVu Sans 2.37 ship in `lib/thecore_download_documents/fonts/` with their licence and are embedded as subsets; sizes and layout are unchanged, but the font is wider than Helvetica: 2,000 short rows take 106 pages instead of 100, and 37 columns of 10 characters fit instead of 38.
- **Every PDF cell is written as its `to_s`** (#5, DLD-007): `Date`, `Time`, `Symbol`, `BigDecimal` and other values no longer raise; `nil` stays an empty cell.
- **Forgiving PDF header and footer** (#6, DLD-006): `nil` is `{}`, String keys are read like Symbol keys, values go through `to_s`.
- **CSV cells are formula-safe** (#7, DLD-014): a String cell starting with `=`, `+`, `-` or `@` gets a leading `'` (OWASP), so a typed value never becomes a formula in a spreadsheet; numbers stay numbers.
- **CSVs start with the UTF-8 byte-order mark** (#8, DLD-016): Excel reads the accents; the separator is still the comma. A script that reads these CSVs must accept (or strip) the BOM.

### Removed
- **The `thecore_ui_rails_admin` and `thecore_ui_commons` dependencies** (#9, DLD-018): the helpers never used them. A host that relied on this gem to bring RailsAdmin must get it from its own dependencies; the only caller, thecore_example_check_items, gets it through thecore_dataentry_commons.
- **The commented rake file** `lib/tasks/thecore_download_documents_tasks.rake` (#10).

### Known
- A cell taller than a page is cut at the page's bottom with no error (prawn-table, also before 3.2.0): open for triage in #13.

## [3.1.1] - 2026-12-11

### Fixed
- **`pdf_table` and `csv_table` no longer change the caller's `rows`** (#3): they built the table with `rows.unshift(table_headers)`, so the caller's array gained the header row; they now use `[table_headers, *rows]`. The output is unchanged (headers first, bold in the PDF). Behaviour inventory entries DLD-001 and DLD-002. The only caller in the release/3 hosts, `thecore_example_check_items` (`RootActions::CheckItems`), builds fresh rows per request and does not rely on the mutation: no host change needed.

## [3.1.0] - 2026-12-10

### Changed
- **On the ATOM test standard** (#2): CI is the thin caller of the ATOM CI line `atom-ci/v3` (lint frozen on 2026-12-10, Dummy app tests on PostgreSQL with a coverage floor, gem SBOM on the GitHub release, bundler-audit, blocking licence gate); `rake test` replaces `bin/test`; the Dummy app is rebuilt on Rails 8.1 and tests cover `pdf_table` and `csv_table`; `docs/BEHAVIOUR_INVENTORY.md` (no optional integrations).
- **The gemspec requires `rails >= 8.1, < 8.2`** and declares `csv`, which the gem requires (a bundled gem since Ruby 3.4). The Gemfile no longer pins `json < 3` (a Rails 7.2 workaround).
- **Licences** (#1): prawn, pdf-core and ttfunk stay; their LICENSE offers GPLv2, GPLv3 or Ruby's terms, so they pass by the ATOM CI line's licence clarification.
